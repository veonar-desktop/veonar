import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Services.Notifications
import "../"

// Notifications: popups only, no history. They stack at the top right,
// below the bar (Overlay layer keeps them above it). Auto-dismiss timing
// follows the freedesktop spec: expireTimeout<0 = server default (5s here),
// 0 = never auto-expire, >0 = app-requested hint (respected as-is).
PanelWindow {
    id: root
    screen: Quickshell.screens[0]

    anchors { top: true; right: true }
    margins { top: Theme.barHeight + 5 + 4; right: 12 }   // clear the bar (height+topMargin) plus a gap, nudged 6px up / 2px left
    implicitWidth: 340
    implicitHeight: toastColumn.implicitHeight
    exclusiveZone: -1   // never reserve space / push other layers around
    color: "transparent"

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-notifications"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    NotificationServer {
        id: notifServer
        keepOnReload: false
        bodySupported: true
        bodyMarkupSupported: true
        imageSupported: true
        actionsSupported: true

        onNotification: (notification) => {
            notification.tracked = true
        }
    }

    Column {
        id: toastColumn
        width: parent.width
        spacing: 8

        Repeater {
            model: notifServer.trackedNotifications

            Rectangle {
                id: toast
                required property var modelData

                width: toastColumn.width
                implicitHeight: contentCol.implicitHeight + 20
                radius: Theme.sectionRadius
                color: Theme.bg1
                border.width: 2
                border.color: {
                    if (modelData.urgency === NotificationUrgency.Critical) return Theme.redBr
                    if (modelData.urgency === NotificationUrgency.Low) return Theme.bg3
                    return Theme.green
                }

                // hovering pauses auto-dismiss; unhovering restarts the full timeout
                MouseArea {
                    id: hoverArea
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.NoButton
                }

                Timer {
                    running: modelData.expireTimeout !== 0 && !hoverArea.containsMouse
                    interval: modelData.expireTimeout > 0 ? modelData.expireTimeout : 5000
                    onTriggered: modelData.expire()
                }

                Column {
                    id: contentCol
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10 }
                    spacing: 6

                    RowLayout {
                        width: parent.width
                        spacing: 8

                        Item {
                            implicitWidth: 28
                            implicitHeight: 28

                            IconImage {
                                anchors.fill: parent
                                visible: modelData.image.length === 0
                                source: modelData.appIcon
                            }
                            Image {
                                anchors.fill: parent
                                visible: modelData.image.length > 0
                                source: modelData.image
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            Text {
                                Layout.fillWidth: true
                                text: modelData.summary
                                color: Theme.fgBright
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSize
                                font.bold: true
                                elide: Text.ElideRight
                                renderType: Text.NativeRendering
                            }
                            Text {
                                Layout.fillWidth: true
                                visible: modelData.appName.length > 0
                                text: modelData.appName
                                color: Theme.fgDim
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSize - 2
                                elide: Text.ElideRight
                                renderType: Text.NativeRendering
                            }
                        }

                        Text {
                            text: "✕"
                            color: Theme.fgDim
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize
                            Layout.alignment: Qt.AlignTop

                            MouseArea {
                                anchors.fill: parent
                                anchors.margins: -6
                                cursorShape: Qt.PointingHandCursor
                                onClicked: modelData.dismiss()
                            }
                        }
                    }

                    Text {
                        width: parent.width
                        visible: modelData.body.length > 0
                        text: modelData.body
                        textFormat: modelData.bodyMarkupSupported ? Text.StyledText : Text.PlainText
                        wrapMode: Text.WordWrap
                        color: Theme.fg
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize - 1
                        renderType: Text.NativeRendering
                    }

                    RowLayout {
                        width: parent.width
                        visible: modelData.actions.length > 0
                        spacing: 6

                        Repeater {
                            model: modelData.actions

                            Rectangle {
                                required property var modelData
                                implicitWidth: actionLabel.implicitWidth + 16
                                implicitHeight: 22
                                radius: Theme.pillRadius
                                color: actionMouse.containsMouse ? Theme.green : Theme.bg2

                                Text {
                                    id: actionLabel
                                    anchors.centerIn: parent
                                    text: parent.modelData.text
                                    color: actionMouse.containsMouse ? Theme.bg0 : Theme.fg
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSize - 1
                                    renderType: Text.NativeRendering
                                }

                                MouseArea {
                                    id: actionMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: parent.modelData.invoke()
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
