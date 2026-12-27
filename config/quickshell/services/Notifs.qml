// Notification daemon + history. Popups respect Do Not Disturb (critical ones always show);
// everything lands in the persisted history shown in the control centre. Live notifications
// stay tracked until dismissed so their actions keep working from the history list.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

Singleton {
    id: root

    property var popups: []          // entries currently shown as popups
    property var history: []         // newest first
    property var live: ({})          // key -> Notification
    property int unread: 0
    readonly property bool dnd: Settings.data.notifications.dnd

    function entryFrom(n) {
        return {
            key: n.id + "-" + Date.now(),
            appName: n.appName || "",
            appIcon: n.appIcon || "",
            // in-memory image data cannot be persisted; keep only real paths/URLs
            image: (n.image || "").startsWith("image://qsimage") ? "" : (n.image || ""),
            liveImage: n.image || "",
            summary: n.summary || "",
            body: n.body || "",
            urgency: n.urgency,
            time: Date.now(),
            actions: n.actions.map(a => ({ identifier: a.identifier, text: a.text }))
        };
    }

    function removePopup(key) { popups = popups.filter(p => p.key !== key); }
    function dismiss(key) {
        live[key]?.dismiss();
        delete live[key];
        history = history.filter(h => h.key !== key);
        removePopup(key);
        save();
    }
    function invoke(key, actionId) {
        const n = live[key];
        n?.actions.find(a => a.identifier === actionId)?.invoke();
        removePopup(key);
    }
    function clearAll() {
        for (const k in live) live[k]?.dismiss();
        live = {};
        history = [];
        popups = [];
        unread = 0;
        save();
    }
    function markRead() { unread = 0; }
    function save() {
        store.items = history.slice(0, Settings.data.notifications.historyLimit)
            .map(h => Object.assign({}, h, { liveImage: undefined }));
    }

    NotificationServer {
        id: server
        keepOnReload: false
        bodySupported: true
        bodyMarkupSupported: true
        actionsSupported: true
        imageSupported: true
        persistenceSupported: true
        onNotification: n => {
            n.tracked = true;
            const e = root.entryFrom(n);
            root.live[e.key] = n;
            n.closed.connect(() => { delete root.live[e.key]; root.removePopup(e.key); });
            root.history = [e].concat(root.history).slice(0, Settings.data.notifications.historyLimit);
            if (!root.dnd || n.urgency === NotificationUrgency.Critical)
                root.popups = [e].concat(root.popups).slice(0, 6);
            root.unread++;
            root.save();
            // cap live notifications so long-running sessions do not pile them up
            const keys = Object.keys(root.live);
            if (keys.length > 60) root.live[keys[0]]?.expire();
        }
    }

    FileView {
        path: Paths.notificationHistory
        printErrors: false
        onLoaded: root.history = store.items ?? []
        onLoadFailed: writeAdapter()
        onAdapterUpdated: writeAdapter()
        JsonAdapter {
            id: store
            property var items: []
        }
    }

    IpcHandler {
        target: "notifications"
        function clear(): void { root.clearAll(); }
        function dnd(): void { Settings.data.notifications.dnd = !Settings.data.notifications.dnd; }
        function count(): int { return root.history.length; }
    }
}
