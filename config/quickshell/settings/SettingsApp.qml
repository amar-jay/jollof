// jollof Settings: a real window (floats via a Hyprland rule) for every option in
// ~/.config/jollof/settings.json, a wallpaper gallery, and a live keybind cheat sheet.
// IPC: qs ipc call settingsapp toggle | open [section]
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import qs.common
import qs.services

Scope {
    id: app
    property bool open: false
    property string section: "appearance"

    readonly property var sections: [
        { id: "appearance", label: "Appearance", glyph: "palette" },
        { id: "bar", label: "Bar", glyph: "toolbar" },
        { id: "dock", label: "Dock", glyph: "dock_to_bottom" },
        { id: "notifications", label: "Notifications", glyph: "notifications" },
        { id: "power", label: "Power & idle", glyph: "battery_charging_full" },
        { id: "nightlight", label: "Night light", glyph: "nightlight" },
        { id: "weather", label: "Weather", glyph: "partly_cloudy_day" },
        { id: "apps", label: "Default apps", glyph: "apps" },
        { id: "keybinds", label: "Keybinds", glyph: "keyboard" },
        { id: "about", label: "About", glyph: "info" }
    ]
    readonly property var cfg: Settings.data

    // ---- bar layout (Settings -> Bar -> Widgets); ids match bar/Bar.qml's `widgets`
    readonly property var barWidgets: [
        { id: "launcher", label: "App launcher button", icon: "apps" },
        { id: "workspaces", label: "Workspaces", icon: "grid_view" },
        { id: "focusedApp", label: "Focused window", icon: "select_window" },
        { id: "clock", label: "Clock (opens the calendar)", icon: "schedule" },
        { id: "media", label: "Media, while something plays", icon: "music_note" },
        { id: "recording", label: "Recording, while recording", icon: "radio_button_checked" },
        { id: "sysstats", label: "System stats", icon: "monitoring" },
        { id: "tray", label: "System tray", icon: "widgets" },
        { id: "volume", label: "Volume", icon: "volume_up" },
        { id: "battery", label: "Battery, on laptops", icon: "battery_full" },
        { id: "status", label: "Network and Bluetooth", icon: "wifi" },
        { id: "power", label: "Power button", icon: "power_settings_new" }
    ]
    readonly property var barDefault: ({ left: ["launcher", "workspaces", "focusedApp"], center: ["clock", "media", "recording"],
                                         right: ["sysstats", "tray", "volume", "battery", "status", "power"] })
    function barSide(id) {
        for (const s of ["left", "center", "right"]) if ((cfg.bar[s] ?? []).includes(id)) return s;
        return "off";
    }
    function setBarSide(id, side) {
        for (const s of ["left", "center", "right"]) {
            const l = cfg.bar[s] ?? [];
            if (l.includes(id) && s !== side) cfg.bar[s] = l.filter(x => x !== id);
        }
        if (side !== "off" && !(cfg.bar[side] ?? []).includes(id)) cfg.bar[side] = (cfg.bar[side] ?? []).concat([id]);
    }
    function moveBarWidget(id, dir) {
        const s = barSide(id);
        if (s === "off") return;
        const l = cfg.bar[s].slice(), i = l.indexOf(id), j = i + dir;
        if (j < 0 || j >= l.length) return;
        [l[i], l[j]] = [l[j], l[i]];
        cfg.bar[s] = l;
    }
    function barIcon(id) { return barWidgets.find(w => w.id === id)?.icon ?? "help"; }

    // ---- dock pins
    function movePin(index, dir) {
        const p = cfg.dock.pinned.slice(), j = index + dir;
        if (j < 0 || j >= p.length) return;
        [p[index], p[j]] = [p[j], p[index]];
        cfg.dock.pinned = p;
    }
    function togglePin(id) {
        const p = cfg.dock.pinned ?? [];
        cfg.dock.pinned = p.includes(id) ? p.filter(x => x !== id) : p.concat([id]);
    }

    IpcHandler {
        target: "settingsapp"
        function toggle(): void { app.open = !app.open; }
        function open(section: string): void { if (section) app.section = section; app.open = true; }
    }
    Connections {
        target: Panels
        function onRequested(name) { if (name === "settings") app.open = !app.open; }
    }

    LazyLoader {
        active: app.open
        FloatingWindow {
            id: win
            title: "jollof Settings"
            implicitWidth: 1040
            implicitHeight: 700
            minimumSize: Qt.size(760, 480)
            color: Theme.glass(Theme.surface)
            visible: true
            onVisibleChanged: if (!visible) app.open = false

            RowLayout {
                anchors.fill: parent
                spacing: 0

                // ---------------- navigation rail
                Rectangle {
                    Layout.fillHeight: true
                    implicitWidth: 232
                    color: Theme.tile(Theme.surfaceContainerLow)
                    ColumnLayout {
                        anchors { fill: parent; margins: Theme.spacingM }
                        spacing: Theme.spacingXS
                        RowLayout {
                            Layout.margins: Theme.spacingS
                            Layout.bottomMargin: Theme.spacingL
                            spacing: Theme.spacingS
                            Rectangle {
                                implicitWidth: 36; implicitHeight: 36; radius: 12
                                color: Theme.primary
                                Icon { anchors.centerIn: parent; name: "tune"; color: Theme.primaryText; filled: true }
                            }
                            Label { text: "Settings"; font.pixelSize: Theme.fontSizeXLarge; font.weight: Font.DemiBold }
                        }
                        Repeater {
                            model: app.sections
                            Rectangle {
                                required property var modelData
                                readonly property bool on: app.section === modelData.id
                                Layout.fillWidth: true
                                implicitHeight: 44
                                radius: 22
                                color: on ? Theme.secondaryContainer : navMouse.containsMouse ? Theme.withAlpha(Theme.surfaceText, 0.06) : "transparent"
                                Behavior on color { ColorAnim {} }
                                RowLayout {
                                    anchors { fill: parent; leftMargin: Theme.spacingL }
                                    spacing: Theme.spacingM
                                    Icon { name: modelData.glyph; filled: on; color: on ? Theme.secondaryContainerText : Theme.surfaceVariantText }
                                    Label { Layout.fillWidth: true; text: modelData.label; font.weight: on ? Font.DemiBold : Font.Medium; color: on ? Theme.secondaryContainerText : Theme.surfaceText }
                                }
                                MouseArea { id: navMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: app.section = modelData.id }
                            }
                        }
                        Item { Layout.fillHeight: true }
                        Label {
                            Layout.margins: Theme.spacingS
                            text: "Saved to ~/.config/jollof/settings.json"
                            color: Theme.surfaceVariantText
                            font.pixelSize: Theme.fontSizeXSmall + 1
                            wrapMode: Text.Wrap
                            Layout.fillWidth: true
                        }
                    }
                }

                // ---------------- content
                Flickable {
                    id: scroller
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    contentHeight: page.implicitHeight + 64
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    // keyboard scrolling: arrows, Page Up/Down, Home/End
                    focus: true
                    function scrollTo(y) { contentY = Math.max(0, Math.min(y, contentHeight - height)); }
                    Keys.onPressed: e => {
                        const step = { [Qt.Key_Down]: 60, [Qt.Key_Up]: -60, [Qt.Key_PageDown]: height * 0.9, [Qt.Key_PageUp]: -height * 0.9 }[e.key];
                        if (step !== undefined) { scrollTo(contentY + step); e.accepted = true; }
                        else if (e.key === Qt.Key_Home) { scrollTo(0); e.accepted = true; }
                        else if (e.key === Qt.Key_End) { scrollTo(contentHeight); e.accepted = true; }
                    }
                    Behavior on contentY { enabled: !scroller.moving; Anim {} }
                    Connections { target: app; function onSectionChanged() { scroller.contentY = 0; } }

                    ColumnLayout {
                        id: page
                        x: 32
                        y: 28
                        width: parent.width - 64
                        spacing: Theme.spacingS

                        Label {
                            text: app.sections.find(s => s.id === app.section)?.label ?? ""
                            font.pixelSize: Theme.fontSizeHeadline
                            font.weight: Font.Medium
                            Layout.bottomMargin: Theme.spacingM
                        }

                        Loader {
                            Layout.fillWidth: true
                            sourceComponent: ({ appearance: appearancePage, bar: barPage, dock: dockPage, notifications: notifPage,
                                                power: powerPage, nightlight: nightPage, weather: weatherPage, apps: appsPage,
                                                keybinds: keybindsPage, about: aboutPage })[app.section]
                        }
                    }
                }
            }
        }
    }

    component Heading: Label {
        Layout.topMargin: Theme.spacingL
        Layout.bottomMargin: Theme.spacingXS
        color: Theme.primary
        font.weight: Font.DemiBold
    }
    component Number: Label {
        Layout.preferredWidth: 64
        horizontalAlignment: Text.AlignRight
        color: Theme.surfaceVariantText
        font.features: ({ "tnum": 1 })
    }

    // ================================================================ pages
    Component {
        id: appearancePage
        ColumnLayout {
            spacing: Theme.spacingS
            Heading { text: "Wallpaper" }
            GridLayout {
                Layout.fillWidth: true
                columns: Math.max(2, Math.floor(width / 200))
                columnSpacing: Theme.spacingS
                rowSpacing: Theme.spacingS
                Repeater {
                    model: Wallpaper.list
                    ClippingRectangle {
                        id: thumb
                        required property string modelData
                        readonly property bool on: Wallpaper.current === modelData
                        Layout.fillWidth: true
                        implicitHeight: width * 9 / 16
                        radius: on ? Theme.radiusXL : Theme.radiusM
                        color: Theme.surfaceContainerHigh
                        border.width: on ? 3 : 0
                        border.color: Theme.primary
                        Behavior on radius { Anim {} }
                        Image {
                            anchors.fill: parent
                            source: Paths.url(modelData)
                            sourceSize: Qt.size(360, 200)
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                        }
                        Rectangle {
                            visible: thumb.on
                            anchors { right: parent.right; top: parent.top; margins: Theme.spacingS }
                            implicitWidth: 28; implicitHeight: 28; radius: 14
                            color: Theme.primary
                            Icon { anchors.centerIn: parent; name: "check"; color: Theme.primaryText; size: 18 }
                        }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Wallpaper.set(modelData) }
                    }
                }
            }
            RowLayout {
                spacing: Theme.spacingS
                Pill { color: Theme.secondaryContainer; onClicked: Wallpaper.random()
                    Icon { name: "shuffle"; color: Theme.secondaryContainerText } Label { text: "Random"; color: Theme.secondaryContainerText; font.weight: Font.DemiBold } }
                Pill { color: Theme.secondaryContainer
                    onClicked: Quickshell.execDetached(["sh", "-c", `jollof wallpaper gen -n 8 -seed $(date +%s) -dir ${Paths.shellQuote(Wallpaper.dir + "/jollof")} && qs ipc call wallpaper random`])
                    Icon { name: "auto_awesome"; color: Theme.secondaryContainerText } Label { text: "Generate new set"; color: Theme.secondaryContainerText; font.weight: Font.DemiBold } }
                Pill { color: Theme.secondaryContainer; onClicked: Quickshell.execDetached(["xdg-open", Wallpaper.dir])
                    Icon { name: "folder_open"; color: Theme.secondaryContainerText } Label { text: "Open folder"; color: Theme.secondaryContainerText; font.weight: Font.DemiBold } }
                Item { Layout.fillWidth: true }
                Label { text: Wallpaper.theming ? "Applying colours…" : Wallpaper.list.length + " wallpapers"; color: Theme.surfaceVariantText }
            }
            SettingRow { title: "Wallpaper folder"; description: "Images here (and in subfolders) appear above"
                TextField { text: app.cfg.wallpaperDir; placeholder: Paths.defaultWallpaperDir; onCommitted: t => app.cfg.wallpaperDir = t } }
            SettingRow { title: "Parallax"; description: "The wallpaper drifts as you move between workspaces"
                Switch { checked: app.cfg.parallax; onToggled: c => app.cfg.parallax = c } }
            SettingRow { title: "Desktop clock"
                Switch { checked: app.cfg.desktop.clock; onToggled: c => app.cfg.desktop.clock = c } }

            Heading { text: "Colours" }
            SettingRow { title: "Mode"
                Segmented { current: app.cfg.themeMode; options: [{ value: "light", label: "Light", icon: "light_mode" }, { value: "dark", label: "Dark", icon: "dark_mode" }]; onSelected: v => app.cfg.themeMode = v } }
            SettingRow { title: "Colours from wallpaper"; description: "Material You palette extracted with matugen; also themes Hyprland, foot, GTK and btop"
                Switch { checked: app.cfg.dynamicColors; onToggled: c => app.cfg.dynamicColors = c } }
            SettingRow {
                visible: !app.cfg.dynamicColors
                title: "Accent colour"
                Repeater {
                    model: ["#8f6cd6", "#3e8ed0", "#29a3a3", "#46a758", "#e2b93d", "#e5733d", "#e5484d", "#c85ec7"]
                    Rectangle {
                        required property string modelData
                        implicitWidth: 30; implicitHeight: 30; radius: 15
                        color: modelData
                        border.width: app.cfg.accentColor === modelData ? 3 : 0
                        border.color: Theme.surfaceText
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: app.cfg.accentColor = parent.modelData }
                    }
                }
            }
            SettingRow { title: "Palette style"; description: "matugen scheme used to build the colours" }
            Flow {
                Layout.fillWidth: true
                spacing: Theme.spacingXS
                Repeater {
                    model: ["tonal-spot", "vibrant", "expressive", "content", "fidelity", "fruit-salad", "rainbow", "neutral", "monochrome"]
                    Pill {
                        id: chip
                        required property string modelData
                        readonly property bool on: app.cfg.scheme === modelData
                        implicitHeight: 34
                        color: on ? Theme.secondaryContainer : "transparent"
                        border.width: on ? 0 : 1
                        border.color: Theme.outline
                        onClicked: app.cfg.scheme = modelData
                        Icon { visible: chip.on; name: "check"; size: 16; color: Theme.secondaryContainerText }
                        Label { text: chip.modelData.replace("-", " "); color: chip.on ? Theme.secondaryContainerText : Theme.surfaceText }
                    }
                }
            }

            Heading { text: "Shape & motion" }
            SettingRow { title: "Corner roundness"
                Slider { implicitWidth: 220; value: app.cfg.cornerScale - 0.25; to: 1.5; onMoved: v => app.cfg.cornerScale = Math.round((v + 0.25) * 20) / 20 }
                Number { text: Math.round(app.cfg.cornerScale * 100) + "%" } }
            SettingRow { title: "Animations"
                Switch { checked: app.cfg.animations; onToggled: c => app.cfg.animations = c } }

            Heading { text: "Blur style" }
            Label {
                Layout.fillWidth: true
                text: "The glass behind the bar, panels, popups and translucent windows. Applies instantly."
                color: Theme.surfaceVariantText
                wrapMode: Text.Wrap
            }
            GridLayout {
                Layout.fillWidth: true
                columns: Math.max(2, Math.floor(width / 190))
                columnSpacing: Theme.spacingS
                rowSpacing: Theme.spacingS
                Repeater {
                    model: Compositor.styles
                    ClippingRectangle {
                        id: blurCard
                        required property var modelData
                        readonly property bool on: app.cfg.blurStyle === modelData.id
                        Layout.fillWidth: true
                        implicitHeight: width * 9 / 16 + 52
                        radius: on ? Theme.radiusXL : Theme.radiusM
                        color: on ? Theme.secondaryContainer : Theme.surfaceContainerLow
                        border.width: on ? 3 : 0
                        border.color: Theme.primary
                        Behavior on radius { Anim {} }
                        Behavior on color { ColorAnim {} }
                        Image {
                            id: blurPreview
                            anchors { left: parent.left; right: parent.right; top: parent.top }
                            height: width * 9 / 16
                            source: Qt.resolvedUrl("blur/" + blurCard.modelData.id + ".jpg")
                            sourceSize.width: 400
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                        }
                        Column {
                            anchors { left: parent.left; right: parent.right; top: blurPreview.bottom; margins: Theme.spacingS }
                            spacing: 0
                            Label {
                                width: parent.width
                                text: blurCard.modelData.label
                                font.weight: Font.DemiBold
                                color: blurCard.on ? Theme.secondaryContainerText : Theme.surfaceText
                            }
                            Label {
                                width: parent.width
                                text: blurCard.modelData.note
                                font.pixelSize: Theme.fontSizeSmall
                                color: blurCard.on ? Theme.secondaryContainerText : Theme.surfaceVariantText
                                elide: Text.ElideRight
                            }
                        }
                        Rectangle {
                            visible: blurCard.on
                            anchors { right: parent.right; top: parent.top; margins: Theme.spacingS }
                            implicitWidth: 28; implicitHeight: 28; radius: 14
                            color: Theme.primary
                            Icon { anchors.centerIn: parent; name: "check"; color: Theme.primaryText; size: 18 }
                        }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: app.cfg.blurStyle = blurCard.modelData.id }
                    }
                }
            }
            SettingRow {
                title: "Blur strength"
                description: "Lighter keeps soft shapes behind the glass (frost shows best); stronger smooths everything out."
                Slider {
                    implicitWidth: 220
                    value: app.cfg.blurStrength
                    onMoved: v => app.cfg.blurStrength = Math.round(v * 100) / 100
                }
                Number { text: Compositor.strengthLabel(app.cfg.blurStrength) }
            }
            SettingRow {
                title: "Panel transparency"
                description: "How much of the glass shows through the bar, dock, panels and popups. Higher is glassier; lower is easier to read over busy wallpapers."
                Slider {
                    implicitWidth: 220
                    to: 0.65
                    value: 1 - app.cfg.panelOpacity
                    onMoved: v => app.cfg.panelOpacity = Math.round((1 - v) * 100) / 100
                }
                Number { text: Math.round((1 - app.cfg.panelOpacity) * 100) + "%" }
            }
        }
    }

    Component {
        id: barPage
        ColumnLayout {
            spacing: Theme.spacingS
            SettingRow { title: "Position"
                Segmented { current: app.cfg.bar.position; options: [{ value: "top", label: "Top" }, { value: "bottom", label: "Bottom" }]; onSelected: v => app.cfg.bar.position = v } }
            SettingRow { title: "Background"; description: "A full-width glass strip behind the widgets. Off: each widget floats as its own pill"
                Switch { checked: app.cfg.bar.background; onToggled: c => app.cfg.bar.background = c } }
            SettingRow { title: "24-hour clock"
                Switch { checked: app.cfg.bar.use24h; onToggled: c => app.cfg.bar.use24h = c } }
            SettingRow { title: "Show seconds"
                Switch { checked: app.cfg.bar.showSeconds; onToggled: c => app.cfg.bar.showSeconds = c } }
            SettingRow { title: "Workspace indicators"; description: "Minimum number shown (more appear as you use them)"
                Slider { implicitWidth: 220; value: app.cfg.bar.workspaces - 1; to: 9; onMoved: v => app.cfg.bar.workspaces = Math.round(v) + 1 }
                Number { text: app.cfg.bar.workspaces } }

            Heading { text: "Widgets" }
            Label {
                Layout.fillWidth: true
                text: "Choose where each widget sits, or turn it off. The arrows reorder it within its side; some widgets only appear when they have something to show."
                color: Theme.surfaceVariantText
                wrapMode: Text.Wrap
            }
            // live preview of the layout
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 44
                radius: 22
                color: Theme.tile(Theme.surfaceContainerLow)
                border.color: Theme.outlineVariant
                border.width: 1
                component PreviewRow: Row {
                    property var ids: []
                    spacing: 6
                    Repeater {
                        model: parent.ids
                        Rectangle {
                            required property string modelData
                            width: 32; height: 28; radius: 14
                            color: Theme.tile(Theme.surfaceContainerHigh)
                            Icon { anchors.centerIn: parent; name: app.barIcon(parent.modelData); size: 16; color: Theme.surfaceText }
                        }
                    }
                }
                PreviewRow { ids: app.cfg.bar.left ?? []; anchors { left: parent.left; leftMargin: 8; verticalCenter: parent.verticalCenter } }
                PreviewRow { ids: app.cfg.bar.center ?? []; anchors.centerIn: parent }
                PreviewRow { ids: app.cfg.bar.right ?? []; anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } }
            }
            Repeater {
                model: app.barWidgets
                SettingRow {
                    id: wrow
                    required property var modelData
                    readonly property string side: app.barSide(modelData.id)
                    icon: modelData.icon
                    title: modelData.label
                    Segmented {
                        current: wrow.side
                        options: [{ value: "left", label: "Left" }, { value: "center", label: "Centre" }, { value: "right", label: "Right" }, { value: "off", label: "Off" }]
                        onSelected: v => app.setBarSide(wrow.modelData.id, v)
                    }
                    IconButton { icon: "arrow_back"; size: 32; opacity: wrow.side === "off" ? 0.3 : 1; enabled: wrow.side !== "off"; onClicked: app.moveBarWidget(wrow.modelData.id, -1) }
                    IconButton { icon: "arrow_forward"; size: 32; opacity: wrow.side === "off" ? 0.3 : 1; enabled: wrow.side !== "off"; onClicked: app.moveBarWidget(wrow.modelData.id, 1) }
                }
            }
            SettingRow { title: "Reset layout"; description: "Put every widget back where it started"
                Pill { color: Theme.secondaryContainer
                    onClicked: { app.cfg.bar.left = app.barDefault.left; app.cfg.bar.center = app.barDefault.center; app.cfg.bar.right = app.barDefault.right; }
                    Label { text: "Reset"; color: Theme.secondaryContainerText; font.weight: Font.DemiBold } } }
        }
    }

    Component {
        id: dockPage
        ColumnLayout {
            id: dockCol
            spacing: Theme.spacingS
            property string query: ""
            readonly property var allApps: DesktopEntries.applications.values
                .filter(e => !e.noDisplay).sort((a, b) => a.name.localeCompare(b.name))
            readonly property var matches: {
                const q = query.trim().toLowerCase();
                const list = q === "" ? allApps
                    : allApps.filter(e => [e.name, e.id, e.genericName ?? "", (e.keywords ?? []).join(" ")].join(" ").toLowerCase().includes(q));
                return list.slice(0, 24);
            }

            SettingRow { title: "Show dock"
                Switch { checked: app.cfg.dock.enabled; onToggled: c => app.cfg.dock.enabled = c } }
            SettingRow { title: "Auto-hide"; description: "Slides away until the pointer reaches the bottom edge"
                Switch { checked: app.cfg.dock.autoHide; onToggled: c => app.cfg.dock.autoHide = c } }
            SettingRow { title: "Show open apps"; description: "Apps that are open but not pinned appear after a divider"
                Switch { checked: app.cfg.dock.showRunning; onToggled: c => app.cfg.dock.showRunning = c } }
            SettingRow { title: "Icon size"
                Slider { implicitWidth: 220; to: 32; value: app.cfg.dock.iconSize - 32; onMoved: v => app.cfg.dock.iconSize = Math.round(v) + 32 }
                Number { text: app.cfg.dock.iconSize + " px" } }
            SettingRow { title: "Magnification"; description: "How much icons grow under the pointer"
                Slider { implicitWidth: 220; to: 0.8; value: app.cfg.dock.magnification; onMoved: v => app.cfg.dock.magnification = Math.round(v * 20) / 20 }
                Number { text: app.cfg.dock.magnification <= 0 ? "Off" : Math.round(app.cfg.dock.magnification * 100) + "%" } }

            Heading { text: "Pinned apps" }
            Label {
                Layout.fillWidth: true
                text: "In the dock: click to open or switch to an app (again cycles its windows), middle-click for a new window, right-click to pin or unpin."
                color: Theme.surfaceVariantText
                wrapMode: Text.Wrap
            }
            Repeater {
                model: app.cfg.dock.pinned
                SettingRow {
                    id: pinRow
                    required property string modelData
                    required property int index
                    readonly property var entry: DesktopEntries.byId(modelData) ?? DesktopEntries.heuristicLookup(modelData)
                    title: entry?.name ?? modelData
                    description: entry ? modelData : modelData + " (not installed)"
                    IconImage { implicitSize: 28; source: pinRow.entry?.icon ? Quickshell.iconPath(pinRow.entry.icon, true) : "" }
                    IconButton { icon: "arrow_upward"; size: 32; opacity: pinRow.index > 0 ? 1 : 0.3; onClicked: app.movePin(pinRow.index, -1) }
                    IconButton { icon: "arrow_downward"; size: 32; opacity: pinRow.index < app.cfg.dock.pinned.length - 1 ? 1 : 0.3; onClicked: app.movePin(pinRow.index, 1) }
                    IconButton { icon: "delete"; size: 32; onClicked: app.togglePin(pinRow.modelData) }
                }
            }

            Heading { text: "Add apps" }
            TextField {
                Layout.fillWidth: true
                placeholder: "Search installed apps"
                onEdited: t => dockCol.query = t
            }
            GridLayout {
                Layout.fillWidth: true
                columns: Math.max(2, Math.floor(width / 200))
                columnSpacing: Theme.spacingS
                rowSpacing: Theme.spacingS
                Repeater {
                    model: dockCol.matches
                    Rectangle {
                        id: appCard
                        required property var modelData
                        readonly property bool pinned: (app.cfg.dock.pinned ?? []).includes(modelData.id)
                        Layout.fillWidth: true
                        implicitHeight: 52
                        radius: Theme.radiusL
                        color: pinned ? Theme.secondaryContainer : cardMouse.containsMouse ? Theme.tile(Theme.surfaceContainerHigh) : Theme.tile(Theme.surfaceContainerLow)
                        Behavior on color { ColorAnim {} }
                        RowLayout {
                            anchors { fill: parent; leftMargin: Theme.spacingM; rightMargin: Theme.spacingM }
                            spacing: Theme.spacingS
                            IconImage { implicitSize: 28; source: Quickshell.iconPath(appCard.modelData.icon || "application-x-executable", "application-x-executable") }
                            Label {
                                Layout.fillWidth: true
                                text: appCard.modelData.name
                                elide: Text.ElideRight
                                color: appCard.pinned ? Theme.secondaryContainerText : Theme.surfaceText
                            }
                            Icon { name: appCard.pinned ? "check" : "add"; size: 18; color: appCard.pinned ? Theme.secondaryContainerText : Theme.surfaceVariantText }
                        }
                        MouseArea { id: cardMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: app.togglePin(appCard.modelData.id) }
                    }
                }
            }
            Label {
                visible: dockCol.matches.length === 0
                text: "No installed app matches \u201c" + dockCol.query + "\u201d"
                color: Theme.surfaceVariantText
            }
        }
    }

    Component {
        id: notifPage
        ColumnLayout {
            spacing: Theme.spacingS
            SettingRow { title: "Do not disturb"; description: "Hide popups; critical notifications still show"
                Switch { checked: app.cfg.notifications.dnd; onToggled: c => app.cfg.notifications.dnd = c } }
            SettingRow { title: "Popup duration"
                Slider { implicitWidth: 220; value: app.cfg.notifications.timeout - 2; to: 18; onMoved: v => app.cfg.notifications.timeout = Math.round(v) + 2 }
                Number { text: app.cfg.notifications.timeout + " s" } }
            SettingRow { title: "History size"
                Slider { implicitWidth: 220; value: app.cfg.notifications.historyLimit - 20; to: 480; onMoved: v => app.cfg.notifications.historyLimit = Math.round(v / 10) * 10 + 20 }
                Number { text: app.cfg.notifications.historyLimit } }
            SettingRow { title: "Clear history"; description: Notifs.history.length + " stored"
                Pill { color: Theme.errorContainer; onClicked: Notifs.clearAll()
                    Label { text: "Clear"; color: Theme.errorContainerText; font.weight: Font.DemiBold } } }
            SettingRow { title: "Send a test notification"
                Pill { color: Theme.secondaryContainer
                    onClicked: Quickshell.execDetached(["notify-send", "-a", "jollof", "-A", "ok=Nice", "Hello from jollof", "Notifications are working"])
                    Label { text: "Send"; color: Theme.secondaryContainerText; font.weight: Font.DemiBold } } }
        }
    }

    Component {
        id: powerPage
        ColumnLayout {
            spacing: Theme.spacingS
            component Minutes: RowLayout {
                id: mins
                property int value
                property int max: 60
                signal changed(int v)
                Slider { implicitWidth: 220; value: mins.value; to: mins.max; onMoved: v => mins.changed(Math.round(v)) }
                Number { text: mins.value === 0 ? "Never" : mins.value + " min" }
            }
            SettingRow { title: "Lock after"; description: "Idle time before the lock screen appears"
                Minutes { value: app.cfg.idle.lockMinutes; onChanged: v => app.cfg.idle.lockMinutes = v } }
            SettingRow { title: "Screen off after"
                Minutes { value: app.cfg.idle.screenOffMinutes; onChanged: v => app.cfg.idle.screenOffMinutes = v } }
            SettingRow { title: "Suspend after"
                Minutes { value: app.cfg.idle.suspendMinutes; max: 120; onChanged: v => app.cfg.idle.suspendMinutes = v } }
            SettingRow { title: "Keep awake"; description: "Pause all of the above for now (also in the control centre)"
                Switch { checked: Idle.caffeine; onToggled: c => Idle.caffeine = c } }
            SettingRow { visible: PowerProfile.available; title: "Power mode"
                Segmented { current: PowerProfile.profile; options: [{ value: "power-saver", label: "Saver" }, { value: "balanced", label: "Balanced" }, { value: "performance", label: "Performance" }]
                    onSelected: v => { Quickshell.execDetached(["powerprofilesctl", "set", v]); PowerProfile.profile = v; } } }
        }
    }

    Component {
        id: nightPage
        ColumnLayout {
            spacing: Theme.spacingS
            SettingRow { title: "Night light"; description: "Warmer colours with hyprsunset"
                Switch { checked: app.cfg.nightLight.enabled; onToggled: c => app.cfg.nightLight.enabled = c } }
            SettingRow { title: "Temperature"
                Slider { implicitWidth: 220; value: app.cfg.nightLight.temperature - 2500; to: 4000; onMoved: v => app.cfg.nightLight.temperature = Math.round(v / 100) * 100 + 2500 }
                Number { text: app.cfg.nightLight.temperature + " K" } }
        }
    }

    Component {
        id: weatherPage
        ColumnLayout {
            spacing: Theme.spacingS
            SettingRow { title: "Weather"; description: "Shown in the calendar. Uses Open-Meteo (no account); requests start only once enabled."
                Switch { checked: app.cfg.weather.enabled; onToggled: c => app.cfg.weather.enabled = c } }
            SettingRow { title: "City"
                TextField { text: app.cfg.weather.city; placeholder: "e.g. Lagos"; onCommitted: t => app.cfg.weather.city = t } }
            SettingRow { title: "Fahrenheit"
                Switch { checked: app.cfg.weather.fahrenheit; onToggled: c => app.cfg.weather.fahrenheit = c } }
            SettingRow {
                visible: Weather.ready
                title: Weather.place + ": " + Math.round(Weather.temp) + Weather.unit + ", " + Weather.describe(Weather.code)
                icon: Weather.glyph(Weather.code, Weather.isDay)
            }
        }
    }

    Component {
        id: appsPage
        ColumnLayout {
            spacing: Theme.spacingS
            SettingRow { title: "Terminal"; TextField { text: app.cfg.apps.terminal; onCommitted: t => app.cfg.apps.terminal = t } }
            SettingRow { title: "File manager"; TextField { text: app.cfg.apps.fileManager; onCommitted: t => app.cfg.apps.fileManager = t } }
            SettingRow { title: "Browser"; TextField { text: app.cfg.apps.browser; onCommitted: t => app.cfg.apps.browser = t } }
            SettingRow { title: "Web search"; description: "%s is replaced by the query"
                TextField { text: app.cfg.apps.searchUrl; onCommitted: t => app.cfg.apps.searchUrl = t } }
            Label {
                Layout.topMargin: Theme.spacingM
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                color: Theme.surfaceVariantText
                text: "Keybinds use the JOLLOF table at the top of ~/.config/hypr/hyprland.lua; override it in ~/.config/hypr/user.lua."
            }
        }
    }

    Component {
        id: keybindsPage
        ColumnLayout {
            id: kb
            spacing: Theme.spacingXS
            property var binds: []
            property string filter: ""
            function mods(mask) {
                const names = [[64, "Super"], [4, "Ctrl"], [8, "Alt"], [1, "Shift"]];
                return names.filter(([bit]) => mask & bit).map(([, n]) => n);
            }
            function keyName(k) {
                const map = { "space": "Space", "Return": "Enter", "period": ".", "comma": ",", "Escape": "Esc", "mouse:272": "Left drag", "mouse:273": "Right drag",
                              "mouse_down": "Scroll down", "mouse_up": "Scroll up", "Print": "PrtSc" };
                return map[k] ?? (k.length === 1 ? k.toUpperCase() : k.replace("XF86", "").replace("switch:on:", ""));
            }
            Process {
                running: true
                command: ["hyprctl", "-j", "binds"]
                stdout: StdioCollector {
                    onStreamFinished: {
                        try {
                            const seen = {};
                            kb.binds = JSON.parse(text).filter(b => b.description).filter(b => {
                                const k = b.modmask + b.key;
                                if (seen[k]) return false;
                                return seen[k] = true;
                            });
                        } catch (e) {}
                    }
                }
            }
            TextField { Layout.fillWidth: true; placeholder: "Filter keybinds…"; onCommitted: t => kb.filter = t.toLowerCase() }
            Item { implicitHeight: Theme.spacingS }
            Repeater {
                model: kb.binds.filter(b => !kb.filter || b.description.toLowerCase().includes(kb.filter) || b.key.toLowerCase().includes(kb.filter))
                Rectangle {
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: 44
                    radius: Theme.radiusM
                    color: Theme.surfaceContainerLow
                    RowLayout {
                        anchors { fill: parent; leftMargin: Theme.spacingL; rightMargin: Theme.spacingM }
                        Label { Layout.fillWidth: true; text: modelData.description }
                        Repeater {
                            model: kb.mods(modelData.modmask).concat([kb.keyName(modelData.key)])
                            Rectangle {
                                required property string modelData
                                implicitHeight: 26
                                implicitWidth: Math.max(26, keyLbl.implicitWidth + 14)
                                radius: 7
                                color: Theme.surfaceContainerHighest
                                border.width: 1
                                border.color: Theme.outlineVariant
                                Label { id: keyLbl; anchors.centerIn: parent; text: modelData; font.family: Theme.monoFont; font.pixelSize: Theme.fontSizeSmall }
                            }
                        }
                    }
                }
            }
        }
    }

    Component {
        id: aboutPage
        ColumnLayout {
            id: about
            spacing: Theme.spacingS
            property string versions: ""
            Process {
                running: true
                command: ["sh", "-c", "printf 'Hyprland\\t%s\\n' \"$(hyprctl version -j 2>/dev/null | sed -n 's/.*\"tag\": \"\\([^\"]*\\)\".*/\\1/p' | head -1)\"; printf 'Quickshell\\t%s\\n' \"$(quickshell --version 2>/dev/null | head -1 | cut -d' ' -f2)\"; printf 'jollof CLI\\t%s\\n' \"$(jollof version 2>/dev/null | cut -d' ' -f2)\"; printf 'matugen\\t%s\\n' \"$(matugen --version 2>/dev/null | cut -d' ' -f2)\""]
                stdout: StdioCollector { onStreamFinished: about.versions = text }
            }
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 120
                radius: Theme.radiusXXL
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: Theme.primaryContainer }
                    GradientStop { position: 1; color: Theme.tertiaryContainer }
                }
                ColumnLayout {
                    anchors { left: parent.left; verticalCenter: parent.verticalCenter; leftMargin: Theme.spacingXL }
                    spacing: 0
                    Label { text: "jollof"; font.pixelSize: 40; font.weight: Font.Bold; color: Theme.primaryContainerText }
                    Label { text: "A Material You desktop for Hyprland, built on Quickshell"; color: Theme.primaryContainerText }
                }
            }
            Repeater {
                model: about.versions.split("\n").filter(l => l)
                SettingRow {
                    required property string modelData
                    title: modelData.split("\t")[0]
                    Label { text: modelData.split("\t")[1] || "—"; color: Theme.surfaceVariantText; font.family: Theme.monoFont }
                }
            }
            Label {
                Layout.topMargin: Theme.spacingM
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                color: Theme.surfaceVariantText
                text: "Design adapted from dux-shell (DankMaterialShell) and crawraps/widgets-collection, both MIT. See ~/.config/quickshell/THIRD_PARTY.md."
            }
        }
    }
}
