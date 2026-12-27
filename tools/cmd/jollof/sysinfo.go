package main

import (
	"bufio"
	"encoding/json"
	"flag"
	"fmt"
	"os"
	"path/filepath"
	"strconv"
	"strings"
	"syscall"
	"time"
)

type Usage struct {
	Used  uint64  `json:"used"`
	Total uint64  `json:"total"`
	Pct   float64 `json:"pct"`
}

type Stats struct {
	CPU    float64    `json:"cpu"`   // whole-machine utilisation, %
	Cores  []float64  `json:"cores"` // per-core utilisation, %
	Mem    Usage      `json:"mem"`   // bytes
	Swap   Usage      `json:"swap"`  // bytes
	Disk   Usage      `json:"disk"`  // bytes, filesystem of -disk (default /)
	Temp   float64    `json:"temp"`  // hottest CPU sensor, °C (0 if unknown)
	NetRx  float64    `json:"netRx"` // bytes/s across non-loopback interfaces
	NetTx  float64    `json:"netTx"`
	Load   [3]float64 `json:"load"`
	Uptime float64    `json:"uptime"` // seconds
}

func cmdSysinfo(args []string) error {
	fs := flag.NewFlagSet("sysinfo", flag.ExitOnError)
	interval := fs.Duration("interval", 2*time.Second, "sampling interval")
	once := fs.Bool("once", false, "print one sample and exit")
	disk := fs.String("disk", "/", "path whose filesystem usage is reported")
	fs.Parse(args)

	enc := json.NewEncoder(os.Stdout)
	prevCPU, _ := readCPU()
	prevRx, prevTx := readNet()
	prevT := time.Now()
	if *once {
		time.Sleep(250 * time.Millisecond)
	}
	for {
		if !*once {
			time.Sleep(*interval)
		}
		now := time.Now()
		dt := now.Sub(prevT).Seconds()
		curCPU, _ := readCPU()
		rx, tx := readNet()

		s := Stats{Mem: Usage{}, Temp: readTemp()}
		if len(curCPU) > 0 && len(prevCPU) == len(curCPU) {
			s.CPU = cpuPct(prevCPU[0], curCPU[0])
			for i := 1; i < len(curCPU); i++ {
				s.Cores = append(s.Cores, cpuPct(prevCPU[i], curCPU[i]))
			}
		}
		s.Mem, s.Swap = readMem()
		s.Disk = readDisk(*disk)
		if dt > 0 {
			s.NetRx = float64(rx-min(rx, prevRx)) / dt
			s.NetTx = float64(tx-min(tx, prevTx)) / dt
		}
		s.Load = readLoad()
		s.Uptime = readUptime()
		if err := enc.Encode(s); err != nil {
			return err // stdout closed: the shell went away
		}
		if *once {
			return nil
		}
		prevCPU, prevRx, prevTx, prevT = curCPU, rx, tx, now
	}
}

type cpuTimes struct{ idle, total uint64 }

// readCPU returns aggregate times first, then one entry per core.
func readCPU() ([]cpuTimes, error) {
	f, err := os.Open("/proc/stat")
	if err != nil {
		return nil, err
	}
	defer f.Close()
	var out []cpuTimes
	sc := bufio.NewScanner(f)
	for sc.Scan() {
		fields := strings.Fields(sc.Text())
		if len(fields) < 5 || !strings.HasPrefix(fields[0], "cpu") {
			continue
		}
		var t cpuTimes
		for i, v := range fields[1:] {
			n, _ := strconv.ParseUint(v, 10, 64)
			t.total += n
			if i == 3 || i == 4 { // idle + iowait
				t.idle += n
			}
		}
		out = append(out, t)
	}
	return out, sc.Err()
}

func cpuPct(a, b cpuTimes) float64 {
	dt := float64(b.total - a.total)
	if dt <= 0 {
		return 0
	}
	return round1(100 * (1 - float64(b.idle-a.idle)/dt))
}

func readMem() (mem, swap Usage) {
	f, err := os.Open("/proc/meminfo")
	if err != nil {
		return
	}
	defer f.Close()
	kv := map[string]uint64{}
	sc := bufio.NewScanner(f)
	for sc.Scan() {
		k, v, ok := strings.Cut(sc.Text(), ":")
		if !ok {
			continue
		}
		n, _ := strconv.ParseUint(strings.Fields(v)[0], 10, 64)
		kv[k] = n * 1024
	}
	mem = mkUsage(kv["MemTotal"]-kv["MemAvailable"], kv["MemTotal"])
	swap = mkUsage(kv["SwapTotal"]-kv["SwapFree"], kv["SwapTotal"])
	return
}

func readDisk(path string) Usage {
	var st syscall.Statfs_t
	if err := syscall.Statfs(path, &st); err != nil {
		return Usage{}
	}
	total := st.Blocks * uint64(st.Bsize)
	free := st.Bavail * uint64(st.Bsize)
	return mkUsage(total-free, total)
}

func mkUsage(used, total uint64) Usage {
	u := Usage{Used: used, Total: total}
	if total > 0 {
		u.Pct = round1(100 * float64(used) / float64(total))
	}
	return u
}

func readNet() (rx, tx uint64) {
	f, err := os.Open("/proc/net/dev")
	if err != nil {
		return
	}
	defer f.Close()
	sc := bufio.NewScanner(f)
	for sc.Scan() {
		name, rest, ok := strings.Cut(sc.Text(), ":")
		name = strings.TrimSpace(name)
		if !ok || name == "lo" {
			continue
		}
		fields := strings.Fields(rest)
		if len(fields) < 9 {
			continue
		}
		r, _ := strconv.ParseUint(fields[0], 10, 64)
		t, _ := strconv.ParseUint(fields[8], 10, 64)
		rx += r
		tx += t
	}
	return
}

// readTemp reports the hottest CPU-ish sensor: hwmon drivers first, then thermal zones.
func readTemp() float64 {
	best := 0.0
	cpuDrivers := map[string]bool{"coretemp": true, "k10temp": true, "zenpower": true, "cpu_thermal": true, "acpitz": true}
	hw, _ := filepath.Glob("/sys/class/hwmon/hwmon*")
	for _, dir := range hw {
		name, _ := os.ReadFile(filepath.Join(dir, "name"))
		if !cpuDrivers[strings.TrimSpace(string(name))] {
			continue
		}
		inputs, _ := filepath.Glob(filepath.Join(dir, "temp*_input"))
		for _, in := range inputs {
			best = max(best, readMilli(in))
		}
	}
	if best == 0 {
		zones, _ := filepath.Glob("/sys/class/thermal/thermal_zone*/temp")
		for _, z := range zones {
			best = max(best, readMilli(z))
		}
	}
	return round1(best)
}

func readMilli(path string) float64 {
	b, err := os.ReadFile(path)
	if err != nil {
		return 0
	}
	n, _ := strconv.ParseFloat(strings.TrimSpace(string(b)), 64)
	return n / 1000
}

func readLoad() (l [3]float64) {
	b, err := os.ReadFile("/proc/loadavg")
	if err != nil {
		return
	}
	f := strings.Fields(string(b))
	for i := 0; i < 3 && i < len(f); i++ {
		l[i], _ = strconv.ParseFloat(f[i], 64)
	}
	return
}

func readUptime() float64 {
	b, err := os.ReadFile("/proc/uptime")
	if err != nil {
		return 0
	}
	var up float64
	fmt.Sscan(string(b), &up)
	return up
}

func round1(f float64) float64 { return float64(int64(f*10+0.5)) / 10 }
