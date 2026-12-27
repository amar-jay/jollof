// Calendar popout under the clock: month grid with week numbers, today highlighted,
// month navigation, and the weather forecast when configured.
// IPC: qs ipc call calendar toggle
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC
import Quickshell
import Quickshell.Io
import qs.common
import qs.services

Scope {
    id: cal
    property date viewDate: new Date()

    PanelHost {
        id: host
        namespace: "jollof-calendar"
        onOpenChanged: if (open) cal.viewDate = new Date()
        content: Component {
            Item {
                Rectangle {
                    id: card
                    width: 380
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: Theme.barAtBottom ? parent.height - height - Theme.barHeight - Theme.barGap * 2 : Theme.barHeight + Theme.barGap * 2
                    height: col.implicitHeight + Theme.spacingL * 2
                    radius: Theme.radiusXXL
                    color: Theme.glass(Theme.surfaceContainer)
                    border.color: Theme.outlineVariant
                    border.width: 1
                    opacity: host.shown ? 1 : 0
                    scale: host.shown ? 1 : 0.95
                    transformOrigin: Theme.barAtBottom ? Item.Bottom : Item.Top
                    Behavior on opacity { EffectAnim {} }
                    Behavior on scale { Anim { duration: Theme.durPanel } }
                    MouseArea { anchors.fill: parent }

                    SystemClock { id: clock; precision: SystemClock.Seconds }

                    ColumnLayout {
                        id: col
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spacingL }
                        spacing: Theme.spacingM

                        // big clock + date
                        ColumnLayout {
                            spacing: 0
                            Label {
                                text: Qt.formatDateTime(clock.date, Settings.data.bar.use24h ? "HH:mm:ss" : "h:mm:ss AP")
                                font.pixelSize: 40
                                font.weight: Font.Light
                                font.features: ({ "tnum": 1 })
                            }
                            Label {
                                text: Qt.formatDateTime(clock.date, "dddd, d MMMM yyyy")
                                color: Theme.primary
                                font.weight: Font.DemiBold
                            }
                        }

                        // month header
                        RowLayout {
                            Layout.fillWidth: true
                            Label {
                                Layout.fillWidth: true
                                text: Qt.formatDate(cal.viewDate, "MMMM yyyy")
                                font.pixelSize: Theme.fontSizeLarge
                                font.weight: Font.DemiBold
                            }
                            IconButton { icon: "today"; size: 32; onClicked: cal.viewDate = new Date() }
                            IconButton { icon: "chevron_left"; size: 32; onClicked: cal.viewDate = new Date(cal.viewDate.getFullYear(), cal.viewDate.getMonth() - 1, 1) }
                            IconButton { icon: "chevron_right"; size: 32; onClicked: cal.viewDate = new Date(cal.viewDate.getFullYear(), cal.viewDate.getMonth() + 1, 1) }
                        }

                        GridLayout {
                            Layout.fillWidth: true
                            columns: 2
                            columnSpacing: Theme.spacingXS
                            rowSpacing: 0

                            Item { implicitWidth: 1; implicitHeight: 1 }
                            QQC.DayOfWeekRow {
                                Layout.fillWidth: true
                                locale: grid.locale
                                delegate: Label {
                                    required property string shortName
                                    text: shortName.slice(0, 2)
                                    horizontalAlignment: Text.AlignHCenter
                                    color: Theme.surfaceVariantText
                                    font.pixelSize: Theme.fontSizeSmall
                                    font.weight: Font.DemiBold
                                }
                            }
                            QQC.WeekNumberColumn {
                                Layout.fillHeight: true
                                month: grid.month
                                year: grid.year
                                locale: grid.locale
                                delegate: Label {
                                    required property int weekNumber
                                    text: weekNumber
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                    color: Theme.outline
                                    font.pixelSize: Theme.fontSizeXSmall
                                }
                            }
                            QQC.MonthGrid {
                                id: grid
                                Layout.fillWidth: true
                                month: cal.viewDate.getMonth()
                                year: cal.viewDate.getFullYear()
                                locale: Qt.locale()
                                delegate: Item {
                                    id: dayCell
                                    required property int day
                                    required property int month
                                    required property bool today
                                    implicitHeight: 38
                                    implicitWidth: 38
                                    readonly property bool isToday: today
                                    readonly property bool inMonth: month === grid.month
                                    Rectangle {
                                        anchors.centerIn: parent
                                        width: 34; height: 34; radius: 17
                                        color: parent.isToday ? Theme.primary : dayMouse.containsMouse ? Theme.withAlpha(Theme.surfaceText, 0.08) : "transparent"
                                    }
                                    Label {
                                        anchors.centerIn: parent
                                        text: dayCell.day
                                        color: parent.isToday ? Theme.primaryText : parent.inMonth ? Theme.surfaceText : Theme.outline
                                        font.weight: parent.isToday ? Font.Bold : Font.Normal
                                        opacity: parent.inMonth ? 1 : 0.5
                                    }
                                    MouseArea { id: dayMouse; anchors.fill: parent; hoverEnabled: true }
                                }
                            }
                        }

                        // weather
                        Rectangle {
                            Layout.fillWidth: true
                            visible: Weather.enabled && Weather.ready
                            implicitHeight: wcol.implicitHeight + Theme.spacingM * 2
                            radius: Theme.radiusXL
                            color: Theme.tile(Theme.surfaceContainerHigh)
                            ColumnLayout {
                                id: wcol
                                anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spacingM }
                                spacing: Theme.spacingS
                                RowLayout {
                                    spacing: Theme.spacingM
                                    Icon { name: Weather.glyph(Weather.code, Weather.isDay); size: 44; color: Theme.primary; filled: true }
                                    ColumnLayout {
                                        spacing: 0
                                        Label { text: Math.round(Weather.temp) + Weather.unit + "  " + Weather.describe(Weather.code); font.pixelSize: Theme.fontSizeLarge; font.weight: Font.DemiBold }
                                        Label {
                                            text: `${Weather.place} · feels ${Math.round(Weather.feelsLike)}° · ${Weather.humidity}% · ${Math.round(Weather.wind)} ${Settings.data.weather.fahrenheit ? "mph" : "km/h"}`
                                            color: Theme.surfaceVariantText
                                            font.pixelSize: Theme.fontSizeSmall
                                        }
                                    }
                                }
                                RowLayout {
                                    Layout.fillWidth: true
                                    Repeater {
                                        model: Weather.daily
                                        ColumnLayout {
                                            required property var modelData
                                            Layout.fillWidth: true
                                            spacing: 2
                                            Label { Layout.alignment: Qt.AlignHCenter; text: Qt.formatDate(new Date(modelData.date + "T12:00"), "ddd"); font.pixelSize: Theme.fontSizeSmall; color: Theme.surfaceVariantText }
                                            Icon { Layout.alignment: Qt.AlignHCenter; name: Weather.glyph(modelData.code, true); size: 22; color: Theme.primary }
                                            Label { Layout.alignment: Qt.AlignHCenter; text: Math.round(modelData.max) + "° " + Math.round(modelData.min) + "°"; font.pixelSize: Theme.fontSizeSmall; font.features: ({ "tnum": 1 }) }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    IpcHandler {
        target: "calendar"
        function toggle(): void { host.toggle(); }
    }
    Connections {
        target: Panels
        function onRequested(name) { if (name === "calendar") host.toggle(); }
    }
}
