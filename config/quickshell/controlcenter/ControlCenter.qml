// Control centre side sheet: quick toggles, sliders, media, notification history, and
// detail pages for Wi-Fi, Bluetooth and audio routing / per-app volume.
// IPC: qs ipc call controlcenter toggle | open | close
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Networking
import Quickshell.Bluetooth
import qs.common
import qs.services
import qs.notifications

Scope {
    id: cc
    property string page: "main"

    readonly property var wifiDevice: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var wifiNetwork: wifiDevice?.networks.values.find(n => n.connected) ?? null
    readonly property var wiredUp: Networking.devices.values.some(d => d.type === DeviceType.Wired && d.connected)
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var btConnected: (adapter?.devices.values ?? []).filter(d => d.connected)

    PanelHost {
        id: host
        namespace: "jollof-controlcenter"
        onOpenChanged: if (open) { cc.page = "main"; Notifs.markRead(); }
        content: Component {
            Item {
                Rectangle {
                    id: sheet
                    width: 440
                    anchors.right: parent.right
                    anchors.rightMargin: Theme.barGap
                    y: Theme.barAtBottom ? parent.height - height - Theme.barHeight - Theme.barGap * 2 : Theme.barHeight + Theme.barGap * 2
                    height: Math.min(parent.height - Theme.barHeight - Theme.barGap * 4, body.implicitHeight + Theme.spacingL * 2)
                    radius: Theme.radiusXXL
                    color: Theme.glass(Theme.surfaceContainer)
                    border.color: Theme.outlineVariant
                    border.width: 1
                    clip: true
                    opacity: host.shown ? 1 : 0
                    transform: Translate { x: host.shown ? 0 : 60; Behavior on x { Anim { duration: Theme.durPanel } } }
                    Behavior on opacity { EffectAnim {} }
                    Behavior on height { Anim {} }
                    MouseArea { anchors.fill: parent }   // keep clicks inside

                    Flickable {
                        anchors.fill: parent
                        anchors.margins: Theme.spacingL
                        contentHeight: body.implicitHeight
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds

                        Item {
                            id: body
                            width: parent.width
                            implicitHeight: cc.page === "main" ? mainPage.implicitHeight
                                          : cc.page === "wifi" ? wifiPage.implicitHeight
                                          : cc.page === "bluetooth" ? btPage.implicitHeight : audioPage.implicitHeight
                            MainPage { id: mainPage; width: parent.width; visible: cc.page === "main" }
                            WifiPage { id: wifiPage; width: parent.width; visible: cc.page === "wifi" }
                            BluetoothPage { id: btPage; width: parent.width; visible: cc.page === "bluetooth" }
                            AudioPage { id: audioPage; width: parent.width; visible: cc.page === "audio" }
                        }
                    }
                }
            }
        }
    }

    // ---------------------------------------------------------------- pages
    component PageHeader: RowLayout {
        id: ph
        property string title
        Layout.fillWidth: true
        spacing: Theme.spacingS
        IconButton { icon: "arrow_back"; onClicked: cc.page = "main" }
        Label { text: ph.title; font.pixelSize: Theme.fontSizeXLarge; font.weight: Font.DemiBold; Layout.fillWidth: true }
    }
    component Card: Rectangle {
        default property alias items: col.data
        Layout.fillWidth: true
        implicitHeight: col.implicitHeight + Theme.spacingM * 2
        radius: Theme.radiusXL
        color: Theme.tile(Theme.surfaceContainerHigh)
        ColumnLayout { id: col; anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spacingM } spacing: Theme.spacingS }
    }
    component SliderRow: RowLayout {
        id: srow
        property string icon
        property real value
        property bool muted: false
        property string details: ""
        signal moved(real v)
        signal iconClicked
        Layout.fillWidth: true
        spacing: Theme.spacingS
        IconButton { icon: srow.icon; tonal: !srow.muted; size: 36; onClicked: srow.iconClicked() }
        Slider { Layout.fillWidth: true; value: srow.value; accent: srow.muted ? Theme.outline : Theme.primary; onMoved: v => srow.moved(v) }
        Label { text: Math.round(srow.value * 100); Layout.preferredWidth: 30; horizontalAlignment: Text.AlignRight; font.features: ({ "tnum": 1 }); color: Theme.surfaceVariantText }
        IconButton { visible: srow.details !== ""; icon: "chevron_right"; size: 30; onClicked: cc.page = srow.details }
    }
    component ListRow: Rectangle {
        id: row
        property string icon
        property string title
        property string subtitle: ""
        property bool active: false
        property string trailing: ""
        signal clicked
        Layout.fillWidth: true
        implicitHeight: 52
        radius: Theme.radiusL
        color: active ? Theme.secondaryContainer : ma.containsMouse ? Theme.withAlpha(Theme.surfaceText, 0.06) : "transparent"
        MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: parent.clicked() }
        RowLayout {
            anchors { fill: parent; leftMargin: Theme.spacingM; rightMargin: Theme.spacingM }
            spacing: Theme.spacingM
            Icon { name: row.icon; filled: row.active; color: row.active ? Theme.secondaryContainerText : Theme.primary; size: 22 }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                Label { Layout.fillWidth: true; text: row.title; color: row.active ? Theme.secondaryContainerText : Theme.surfaceText; font.weight: Font.Medium }
                Label { Layout.fillWidth: true; visible: text !== ""; text: row.subtitle; font.pixelSize: Theme.fontSizeSmall; color: row.active ? Theme.secondaryContainerText : Theme.surfaceVariantText }
            }
            Label { visible: text !== ""; text: row.trailing; font.pixelSize: Theme.fontSizeSmall; color: Theme.surfaceVariantText }
        }
    }

    component MainPage: ColumnLayout {
        spacing: Theme.spacingM

        // header: avatar, user, uptime, actions
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingM
            ClippingRectangle {     // clips the photo to the circle
                implicitWidth: 48; implicitHeight: 48; radius: 24
                color: Theme.primaryContainer
                Label {
                    anchors.centerIn: parent
                    visible: avatar.status !== Image.Ready
                    text: Paths.user.charAt(0).toUpperCase()
                    font.pixelSize: 22; font.weight: Font.Bold
                    color: Theme.primaryContainerText
                }
                Image { id: avatar; anchors.fill: parent; source: Paths.avatarUrl; fillMode: Image.PreserveAspectCrop; visible: status === Image.Ready; cache: false }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                Label { text: Paths.user; font.pixelSize: Theme.fontSizeLarge; font.weight: Font.DemiBold }
                Label { text: "up " + SysInfo.duration(SysInfo.uptime); color: Theme.surfaceVariantText; font.pixelSize: Theme.fontSizeSmall }
            }
            IconButton { icon: "settings"; tonal: true; onClicked: { host.open = false; Panels.toggle("settings"); } }
            IconButton { icon: "lock"; tonal: true; onClicked: { host.open = false; Session.lock(); } }
            IconButton { icon: "power_settings_new"; tonal: true; onClicked: { host.open = false; Session.powerMenuRequested(); } }
        }

        // quick toggles
        GridLayout {
            Layout.fillWidth: true
            columns: 2
            columnSpacing: Theme.spacingS
            rowSpacing: Theme.spacingS

            QuickToggle {
                Layout.fillWidth: true
                visible: cc.wifiDevice !== null || cc.wiredUp
                icon: cc.wiredUp ? "lan" : Networking.wifiEnabled ? "wifi" : "wifi_off"
                label: cc.wiredUp ? "Ethernet" : "Wi-Fi"
                sublabel: cc.wiredUp ? "Connected" : !Networking.wifiEnabled ? "Off" : cc.wifiNetwork ? cc.wifiNetwork.name : "Not connected"
                active: cc.wiredUp || Networking.wifiEnabled
                hasDetails: cc.wifiDevice !== null
                onToggled: Networking.wifiEnabled = !Networking.wifiEnabled
                onDetails: cc.page = "wifi"
            }
            QuickToggle {
                Layout.fillWidth: true
                visible: cc.adapter !== null
                icon: cc.adapter?.enabled ? "bluetooth" : "bluetooth_disabled"
                label: "Bluetooth"
                sublabel: !cc.adapter?.enabled ? "Off" : cc.btConnected.length ? cc.btConnected.map(d => d.name).join(", ") : "On"
                active: cc.adapter?.enabled ?? false
                hasDetails: true
                onToggled: if (cc.adapter) cc.adapter.enabled = !cc.adapter.enabled
                onDetails: cc.page = "bluetooth"
            }
            QuickToggle {
                Layout.fillWidth: true
                icon: Settings.data.notifications.dnd ? "notifications_off" : "notifications_active"
                label: "Do not disturb"
                sublabel: Settings.data.notifications.dnd ? "On" : "Off"
                active: Settings.data.notifications.dnd
                onToggled: Settings.data.notifications.dnd = !Settings.data.notifications.dnd
            }
            QuickToggle {
                Layout.fillWidth: true
                icon: "nightlight"
                label: "Night light"
                sublabel: NightLight.enabled ? NightLight.temperature + " K" : "Off"
                active: NightLight.enabled
                onToggled: Settings.data.nightLight.enabled = !Settings.data.nightLight.enabled
            }
            QuickToggle {
                Layout.fillWidth: true
                icon: "coffee"
                label: "Keep awake"
                sublabel: Idle.caffeine ? "Screen stays on" : "Off"
                active: Idle.caffeine
                onToggled: Idle.caffeine = !Idle.caffeine
            }
            QuickToggle {
                Layout.fillWidth: true
                icon: Settings.data.themeMode === "dark" ? "dark_mode" : "light_mode"
                label: "Dark mode"
                sublabel: Wallpaper.theming ? "Applying…" : Settings.data.themeMode === "dark" ? "On" : "Off"
                active: Settings.data.themeMode === "dark"
                onToggled: Settings.data.themeMode = Settings.data.themeMode === "dark" ? "light" : "dark"
            }
            QuickToggle {
                Layout.fillWidth: true
                visible: Audio.source !== null
                icon: Audio.micMuted ? "mic_off" : "mic"
                label: "Microphone"
                sublabel: Audio.micMuted ? "Muted" : "On"
                active: !Audio.micMuted
                onToggled: Audio.toggleMic()
            }
            QuickToggle {
                Layout.fillWidth: true
                icon: Recorder.recording ? "stop_circle" : "screen_record"
                label: "Screen record"
                sublabel: Recorder.recording ? Recorder.fmt(Recorder.elapsed) : "Right-click: region"
                active: Recorder.recording
                hasDetails: false
                onToggled: { host.open = false; Recorder.recording ? Recorder.stop() : recordDelay.start(); }
                onSecondary: { host.open = false; regionDelay.start(); }
                Timer { id: recordDelay; interval: 500; onTriggered: Recorder.start("screen", false) }
                Timer { id: regionDelay; interval: 500; onTriggered: Recorder.start("region", false) }
            }
            QuickToggle {
                Layout.fillWidth: true
                visible: PowerProfile.available
                icon: PowerProfile.glyph
                label: "Power mode"
                sublabel: PowerProfile.label
                active: PowerProfile.profile !== "balanced"
                onToggled: PowerProfile.cycle()
            }
        }

        // sliders
        Card {
            SliderRow {
                visible: Audio.sink !== null
                icon: Audio.muted ? "volume_off" : Audio.volume < 0.5 ? "volume_down" : "volume_up"
                value: Audio.volume
                muted: Audio.muted
                details: "audio"
                onMoved: v => Audio.setVolume(v)
                onIconClicked: Audio.toggleMute()
            }
            SliderRow {
                visible: Audio.source !== null
                icon: Audio.micMuted ? "mic_off" : "mic"
                value: Audio.micVolume
                muted: Audio.micMuted
                details: "audio"
                onMoved: v => Audio.setMic(v)
                onIconClicked: Audio.toggleMic()
            }
            SliderRow {
                visible: Brightness.available
                icon: "brightness_6"
                value: Brightness.value
                onMoved: v => Brightness.set(v)
            }
        }

        MediaCard { Layout.fillWidth: true }

        // notification history
        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: Theme.spacingS
            Label { text: "Notifications"; font.pixelSize: Theme.fontSizeLarge; font.weight: Font.DemiBold }
            Rectangle {
                visible: Notifs.history.length > 0
                implicitWidth: countLbl.implicitWidth + 12; implicitHeight: 20; radius: 10
                color: Theme.primaryContainer
                Label { id: countLbl; anchors.centerIn: parent; text: Notifs.history.length; font.pixelSize: Theme.fontSizeSmall; color: Theme.primaryContainerText }
            }
            Item { Layout.fillWidth: true }
            Pill {
                visible: Notifs.history.length > 0
                implicitHeight: 30
                color: "transparent"
                onClicked: Notifs.clearAll()
                Icon { name: "clear_all"; size: 18; color: Theme.primary }
                Label { text: "Clear all"; color: Theme.primary; font.weight: Font.DemiBold }
            }
        }
        Column {
            Layout.fillWidth: true
            spacing: Theme.spacingS
            Repeater {
                model: Notifs.history.slice(0, 40)
                NotificationCard { popup: false; width: parent.width }
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            Layout.topMargin: Theme.spacingL
            Layout.bottomMargin: Theme.spacingL
            visible: Notifs.history.length === 0
            spacing: Theme.spacingXS
            Icon { Layout.alignment: Qt.AlignHCenter; name: "notifications_paused"; size: 36; color: Theme.outline }
            Label { Layout.alignment: Qt.AlignHCenter; text: "You're all caught up"; color: Theme.surfaceVariantText }
        }
    }

    component WifiPage: ColumnLayout {
        id: wifiRoot
        spacing: Theme.spacingS
        property string pskFor: ""
        onVisibleChanged: if (cc.wifiDevice) cc.wifiDevice.scannerEnabled = visible
        PageHeader { title: "Wi-Fi" }
        RowLayout {
            Layout.fillWidth: true
            Label { text: Networking.wifiEnabled ? "On" : "Off"; Layout.fillWidth: true; color: Theme.surfaceVariantText }
            Pill {
                implicitHeight: 32
                color: Networking.wifiEnabled ? Theme.primary : Theme.surfaceContainerHighest
                onClicked: Networking.wifiEnabled = !Networking.wifiEnabled
                Label { text: Networking.wifiEnabled ? "Turn off" : "Turn on"; color: Networking.wifiEnabled ? Theme.primaryText : Theme.surfaceText; font.weight: Font.DemiBold }
            }
        }
        Repeater {
            model: (cc.wifiDevice?.networks.values ?? []).slice().sort((a, b) => b.connected - a.connected || b.signalStrength - a.signalStrength)
            ColumnLayout {
                required property var modelData
                Layout.fillWidth: true
                spacing: Theme.spacingXS
                ListRow {
                    icon: modelData.signalStrength > 0.75 ? "signal_wifi_4_bar" : modelData.signalStrength > 0.5 ? "network_wifi_3_bar" : modelData.signalStrength > 0.25 ? "network_wifi_2_bar" : "network_wifi_1_bar"
                    title: modelData.name
                    subtitle: modelData.connected ? "Connected" : modelData.stateChanging ? "Connecting…" : modelData.known ? "Saved" : ""
                    trailing: modelData.security !== WifiSecurityType.None && modelData.security !== undefined ? "🔒" : ""
                    active: modelData.connected
                    onClicked: {
                        if (modelData.connected) modelData.disconnect();
                        else if (modelData.known || modelData.security === WifiSecurityType.None) modelData.connect();
                        else wifiRoot.pskFor = wifiRoot.pskFor === modelData.name ? "" : modelData.name;
                    }
                }
                Rectangle {   // password prompt for new secured networks
                    visible: wifiRoot.pskFor === modelData.name
                    Layout.fillWidth: true
                    implicitHeight: 44
                    radius: 22
                    color: Theme.tile(Theme.surfaceContainerHighest)
                    RowLayout {
                        anchors { fill: parent; leftMargin: Theme.spacingL; rightMargin: Theme.spacingXS }
                        TextInput {
                            id: psk
                            Layout.fillWidth: true
                            echoMode: TextInput.Password
                            color: Theme.surfaceText
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSizeMedium
                            focus: visible
                            onAccepted: { modelData.connectWithPsk(text); wifiRoot.pskFor = ""; }
                        }
                        IconButton { icon: "arrow_forward"; active: true; size: 36; onClicked: psk.accepted() }
                    }
                }
            }
        }
    }

    component BluetoothPage: ColumnLayout {
        spacing: Theme.spacingS
        onVisibleChanged: if (cc.adapter?.enabled) cc.adapter.discovering = visible
        PageHeader { title: "Bluetooth" }
        RowLayout {
            Layout.fillWidth: true
            Label { text: cc.adapter?.discovering ? "Searching for devices…" : cc.adapter?.name ?? ""; Layout.fillWidth: true; color: Theme.surfaceVariantText }
            Pill {
                implicitHeight: 32
                color: cc.adapter?.enabled ? Theme.primary : Theme.surfaceContainerHighest
                onClicked: if (cc.adapter) cc.adapter.enabled = !cc.adapter.enabled
                Label { text: cc.adapter?.enabled ? "Turn off" : "Turn on"; color: cc.adapter?.enabled ? Theme.primaryText : Theme.surfaceText; font.weight: Font.DemiBold }
            }
        }
        Repeater {
            model: (cc.adapter?.devices.values ?? []).slice().sort((a, b) => b.connected - a.connected || b.paired - a.paired)
            ListRow {
                required property var modelData
                icon: (modelData.icon || "").includes("audio") ? "headphones" : (modelData.icon || "").includes("input") ? "keyboard" : (modelData.icon || "").includes("phone") ? "smartphone" : "bluetooth"
                title: modelData.name || modelData.address
                subtitle: modelData.connected ? "Connected" + (modelData.batteryAvailable ? " · " + Math.round(modelData.battery * 100) + "%" : "")
                        : modelData.pairing ? "Pairing…" : modelData.paired ? "Paired" : ""
                active: modelData.connected
                onClicked: modelData.connected ? modelData.disconnect() : modelData.paired ? modelData.connect() : modelData.pair()
            }
        }
    }

    component AudioPage: ColumnLayout {
        spacing: Theme.spacingS
        PageHeader { title: "Sound" }
        Label { text: "Output"; color: Theme.primary; font.weight: Font.DemiBold; Layout.topMargin: Theme.spacingS }
        Repeater {
            model: Audio.sinks
            ListRow {
                required property var modelData
                icon: "speaker"
                title: Audio.name(modelData)
                active: modelData === Audio.sink
                onClicked: Audio.setDefaultSink(modelData)
            }
        }
        Label { visible: Audio.sources.length > 0; text: "Input"; color: Theme.primary; font.weight: Font.DemiBold; Layout.topMargin: Theme.spacingS }
        Repeater {
            model: Audio.sources
            ListRow {
                required property var modelData
                icon: "mic"
                title: Audio.name(modelData)
                active: modelData === Audio.source
                onClicked: Audio.setDefaultSource(modelData)
            }
        }
        Label { visible: Audio.streams.length > 0; text: "Apps"; color: Theme.primary; font.weight: Font.DemiBold; Layout.topMargin: Theme.spacingS }
        Repeater {
            model: Audio.streams
            ColumnLayout {
                required property var modelData
                Layout.fillWidth: true
                spacing: 0
                Label {
                    text: modelData.properties["application.name"] || Audio.name(modelData)
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.surfaceVariantText
                    Layout.leftMargin: Theme.spacingXS
                }
                SliderRow {
                    icon: modelData.audio.muted ? "volume_off" : "graphic_eq"
                    value: modelData.audio.volume
                    muted: modelData.audio.muted
                    onMoved: v => modelData.audio.volume = v
                    onIconClicked: modelData.audio.muted = !modelData.audio.muted
                }
            }
        }
    }

    IpcHandler {
        target: "controlcenter"
        function toggle(): void { host.toggle(); }
        function open(): void { host.open = true; }
        function close(): void { host.open = false; }
    }
    Connections {
        target: Panels
        function onRequested(name) { if (name === "controlcenter") host.toggle(); }
    }
}
