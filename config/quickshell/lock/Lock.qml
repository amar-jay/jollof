// Secure lock screen (ext-session-lock): the compositor keeps the session locked even if
// the shell dies. PAM checks the password. Also owns idle handling: lock, screen off and
// optional suspend after the timeouts in Settings (keep-awake inhibits all of them).
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam
import qs.common
import qs.services

Scope {
    id: root
    property string password: ""
    property string message: ""
    property bool failed: false
    property bool busy: false
    property bool unlocking: false
    property int failCount: 0

    function lock() {
        if (Session.locked) return;
        password = ""; message = ""; failed = false; unlocking = false;
        Session.locked = true;
    }
    function submit() {
        if (busy || password === "") return;
        busy = true;
        failed = false;
        message = "Checking…";
        pam.start();
    }

    Connections {
        target: Session
        function onLockRequested() { root.lock(); }
    }

    PamContext {
        id: pam
        configDirectory: Quickshell.shellPath("lock/pam")
        config: "password.conf"
        onPamMessage: { if (responseRequired) respond(root.password); }
        onCompleted: result => {
            root.busy = false;
            if (result === PamResult.Success) {
                root.message = "";
                root.failCount = 0;
                root.unlocking = true;          // fade out, then release the lock
                unlockTimer.start();
            } else {
                root.failCount++;
                root.failed = true;
                root.password = "";
                root.message = root.failCount >= 3 ? "Incorrect password (" + root.failCount + " attempts)" : "Incorrect password";
            }
        }
        onError: err => { root.busy = false; root.failed = true; root.message = "Authentication error"; }
    }
    Timer { id: unlockTimer; interval: 420; onTriggered: { Session.locked = false; root.password = ""; } }

    WlSessionLock {
        id: sessionLock
        locked: Session.locked
        WlSessionLockSurface {
            color: "black"
            LockSurface { anchors.fill: parent; lockRoot: root }
        }
    }

    // ---------------------------------------------------------------- idle
    IdleMonitor {
        enabled: Settings.data.idle.lockMinutes > 0 && !Idle.caffeine
        timeout: Settings.data.idle.lockMinutes * 60
        respectInhibitors: true
        onIsIdleChanged: if (isIdle) root.lock()
    }
    IdleMonitor {
        enabled: Settings.data.idle.screenOffMinutes > 0 && !Idle.caffeine
        timeout: Settings.data.idle.screenOffMinutes * 60
        respectInhibitors: true
        onIsIdleChanged: Hypr.dpms(!isIdle)
    }
    IdleMonitor {
        enabled: Settings.data.idle.suspendMinutes > 0 && !Idle.caffeine
        timeout: Settings.data.idle.suspendMinutes * 60
        respectInhibitors: true
        onIsIdleChanged: if (isIdle) Session.suspend()
    }

    IpcHandler {
        target: "lock"
        function lock(): void { root.lock(); }
        function isLocked(): bool { return Session.locked; }
    }
}
