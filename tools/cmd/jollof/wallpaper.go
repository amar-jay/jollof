package main

import (
	"flag"
	"fmt"
	"image"
	"image/color"
	"image/png"
	"math"
	"math/rand/v2"
	"os"
	"path/filepath"
	"runtime"
	"sync"
)

func cmdWallpaper(args []string) error {
	if len(args) == 0 || args[0] != "gen" {
		return fmt.Errorf("usage: jollof wallpaper gen [-n 8] [-dir DIR] [-size 2560x1440] [-seed N] [-style aurora|waves|mixed]")
	}
	fs := flag.NewFlagSet("wallpaper gen", flag.ExitOnError)
	n := fs.Int("n", 8, "number of wallpapers")
	dir := fs.String("dir", filepath.Join(home(), "Pictures", "Wallpapers", "jollof"), "output directory")
	size := fs.String("size", "2560x1440", "resolution WxH")
	seed := fs.Uint64("seed", 7, "random seed (same seed, same wallpapers)")
	style := fs.String("style", "mixed", "aurora | waves | mixed")
	fs.Parse(args[1:])

	var w, h int
	if _, err := fmt.Sscanf(*size, "%dx%d", &w, &h); err != nil || w < 16 || h < 16 {
		return fmt.Errorf("bad -size %q", *size)
	}
	if err := os.MkdirAll(*dir, 0o755); err != nil {
		return err
	}
	for i := 0; i < *n; i++ {
		rng := rand.New(rand.NewPCG(*seed, uint64(i)))
		// spread base hues around the wheel so every wallpaper themes differently
		hue := math.Mod(float64(i)*360/float64(*n)+rng.Float64()*20, 360)
		s := *style
		if s == "mixed" {
			s = []string{"aurora", "waves"}[i%2]
		}
		var img *image.NRGBA
		switch s {
		case "aurora":
			img = renderAurora(w, h, hue, rng)
		case "waves":
			img = renderWaves(w, h, hue, rng)
		default:
			return fmt.Errorf("unknown -style %q", s)
		}
		path := filepath.Join(*dir, fmt.Sprintf("jollof-%02d-%s-%03.0f.png", i+1, s, hue))
		if err := writePNG(path, img); err != nil {
			return err
		}
		fmt.Println(path)
	}
	return nil
}

type rgb struct{ r, g, b float64 }

func (a rgb) add(b rgb, k float64) rgb { return rgb{a.r + b.r*k, a.g + b.g*k, a.b + b.b*k} }
func (a rgb) mix(b rgb, t float64) rgb {
	return rgb{a.r + (b.r-a.r)*t, a.g + (b.g-a.g)*t, a.b + (b.b-a.b)*t}
}

func hsl(h, s, l float64) rgb {
	h = math.Mod(h+360, 360) / 360
	f := func(n float64) float64 {
		k := math.Mod(n+h*12, 12)
		a := s * math.Min(l, 1-l)
		return l - a*math.Max(-1, math.Min(math.Min(k-3, 9-k), 1))
	}
	return rgb{f(0), f(8), f(4)}
}

type blob struct {
	cx, cy, rx, ry, cos, sin, k float64
	c                           rgb
}

// renderAurora: domain-warped anisotropic gaussian light blobs on a near-black tinted base.
func renderAurora(w, h int, hue float64, rng *rand.Rand) *image.NRGBA {
	base := hsl(hue+200, 0.35, 0.045)
	var blobs []blob
	nb := 5 + rng.IntN(3)
	for i := 0; i < nb; i++ {
		hh := hue + (rng.Float64()*2-1)*55
		if i == nb-1 {
			hh = hue + 150 + rng.Float64()*60 // one complementary accent
		}
		a := rng.Float64() * math.Pi
		r := 0.16 + rng.Float64()*0.26
		blobs = append(blobs, blob{
			cx: rng.Float64()*1.2 - 0.1, cy: rng.Float64()*1.1 - 0.05,
			rx: r * (1 + rng.Float64()), ry: r * (0.35 + rng.Float64()*0.5),
			cos: math.Cos(a), sin: math.Sin(a),
			k: 0.45 + rng.Float64()*0.45,
			c: hsl(hh, 0.6+rng.Float64()*0.3, 0.36+rng.Float64()*0.14),
		})
	}
	warpA, warpF, ph := 0.06+rng.Float64()*0.06, 3+rng.Float64()*4, rng.Float64()*6.28
	aspect := float64(w) / float64(h)

	return render(w, h, rng.Uint64(), func(u, v float64) rgb {
		x := u*aspect + warpA*math.Sin(warpF*v+ph)
		y := v + warpA*math.Cos(warpF*u*aspect+ph*1.3)
		c := base
		for _, b := range blobs {
			dx, dy := x-b.cx*aspect, y-b.cy
			px := (dx*b.cos + dy*b.sin) / b.rx
			py := (-dx*b.sin + dy*b.cos) / b.ry
			c = c.add(b.c, b.k*math.Exp(-(px*px+py*py)))
		}
		// soft tone-map keeps overlaps luminous instead of clipping
		tm := func(x float64) float64 { return 1 - math.Exp(-1.2*x) }
		c = rgb{tm(c.r), tm(c.g), tm(c.b)}
		vig := 1 - 0.45*math.Pow(math.Hypot(u-0.5, v-0.5)*1.25, 2.2)
		return rgb{c.r * vig, c.g * vig, c.b * vig}
	})
}

// renderWaves: layered sine-sum ridgelines over a vertical gradient sky with a sun glow.
func renderWaves(w, h int, hue float64, rng *rand.Rand) *image.NRGBA {
	skyTop, skyHorizon := hsl(hue-30, 0.45, 0.07), hsl(hue+20, 0.6, 0.48)
	sunX, sunY := 0.25+rng.Float64()*0.5, 0.25+rng.Float64()*0.2
	sun := hsl(hue+35, 0.9, 0.75)
	type layer struct {
		base, amp float64
		f, ph     [3]float64
		c         rgb
	}
	var layers []layer
	nl := 5
	for i := 0; i < nl; i++ {
		t := float64(i) / float64(nl-1)
		var L layer
		L.base = 0.42 + t*0.45
		L.amp = 0.03 + rng.Float64()*0.05
		for k := 0; k < 3; k++ {
			L.f[k] = (1.5 + rng.Float64()*3) * float64(k+1)
			L.ph[k] = rng.Float64() * 6.28
		}
		L.c = hsl(hue-10*t, 0.5-0.15*t, 0.42-0.36*t)
		layers = append(layers, L)
	}
	return render(w, h, rng.Uint64(), func(u, v float64) rgb {
		c := skyTop.mix(skyHorizon, math.Pow(math.Min(v/0.55, 1), 1.6))
		d := math.Hypot((u-sunX)*1.6, v-sunY)
		c = c.add(sun, 0.85*math.Exp(-d*d*22)+0.25*math.Exp(-d*d*3))
		for _, L := range layers {
			y := L.base
			for k := 0; k < 3; k++ {
				y += L.amp / float64(k+1) * math.Sin(L.f[k]*u*math.Pi+L.ph[k])
			}
			if v > y {
				fog := math.Exp(-(v - y) * 9)
				c = L.c.mix(c, 0.25*fog)
			}
		}
		return rgb{math.Min(c.r, 1), math.Min(c.g, 1), math.Min(c.b, 1)}
	})
}

// render evaluates shade(u,v) per pixel in parallel and adds triangular grain to kill banding.
func render(w, h int, seed uint64, shade func(u, v float64) rgb) *image.NRGBA {
	img := image.NewNRGBA(image.Rect(0, 0, w, h))
	rows := make(chan int, h)
	for y := 0; y < h; y++ {
		rows <- y
	}
	close(rows)
	var wg sync.WaitGroup
	for t := 0; t < runtime.NumCPU(); t++ {
		wg.Add(1)
		go func() {
			defer wg.Done()
			for y := range rows {
				rng := rand.New(rand.NewPCG(seed, uint64(y)))
				for x := 0; x < w; x++ {
					c := shade(float64(x)/float64(w), float64(y)/float64(h))
					g := (rng.Float64() - rng.Float64()) * 3.0 / 255
					img.SetNRGBA(x, y, color.NRGBA{q(c.r + g), q(c.g + g), q(c.b + g), 255})
				}
			}
		}()
	}
	wg.Wait()
	return img
}

func q(f float64) uint8 { return uint8(math.Max(0, math.Min(255, math.Round(f*255)))) }

func writePNG(path string, img image.Image) error {
	f, err := os.Create(path)
	if err != nil {
		return err
	}
	enc := png.Encoder{CompressionLevel: png.BestSpeed}
	if err := enc.Encode(f, img); err != nil {
		f.Close()
		return err
	}
	return f.Close()
}
