import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications

Scope {
    id: root

    required property var screen
    required property bool dndOn
    required property bool suppressedByOverlay
    property int unreadCount: 0

    property var currentNotif: null
    property string appName: ""
    property string titleText: ""
    property string bodyText: ""
    property bool showing: false

    NotificationServer {
        id: server
        bodySupported: true
        bodyMarkupSupported: false
        actionsSupported: false
        imageSupported: false
        persistenceSupported: false

        onNotification: notification => {
            notification.tracked = true;
            root.unreadCount++;
            if (root.dndOn) return;
            root.currentNotif = notification;
            root.appName = (notification.appName || "SYSTEM").toUpperCase();
            root.titleText = notification.summary || "";
            root.bodyText = notification.body || "";
            root.showing = true;
            openAnim.restart();
            dismissTimer.restart();
        }
    }

    function dismiss() {
        dismissTimer.stop();
        if (currentNotif) {
            try { currentNotif.dismiss(); } catch (e) {}
            currentNotif = null;
        }
        showing = false;
        unreadCount = 0;
    }

    function clearUnread() {
        unreadCount = 0;
    }

    function inspectMetrics() {
        return {
            showing: root.showing,
            unreadCount: root.unreadCount,
            appName: root.appName,
            titleText: root.titleText,
            bodyText: root.bodyText,
            cardWidth: cardRect.width,
            cardHeight: cardRect.height,
            cardRadius: cardRect.radius
        };
    }

    Timer {
        id: dismissTimer
        interval: 6000
        repeat: false
        onTriggered: {
            if (root.currentNotif) {
                try { root.currentNotif.expire(); } catch (e) {}
                root.currentNotif = null;
            }
            root.showing = false;
        }
    }

    PanelWindow {
        id: notifyWin
        screen: root.screen
        visible: root.showing && !root.suppressedByOverlay
        WlrLayershell.namespace: "colophon-notify"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        exclusiveZone: -1
        anchors {
            top: true
            right: true
        }
        margins.top: 46
        margins.right: 10
        implicitWidth: 360
        implicitHeight: Math.max(88, Math.round(cardRect.height))
        color: "transparent"

        Item {
            id: animHost
            anchors.fill: parent
            property real animOpacity: 1.0
            property real animY: 0.0

            ParallelAnimation {
                id: openAnim
                NumberAnimation {
                    target: animHost
                    property: "animOpacity"
                    from: 0.0
                    to: 1.0
                    duration: 140
                    easing.type: Easing.OutCubic
                }
                NumberAnimation {
                    target: animHost
                    property: "animY"
                    from: -6.0
                    to: 0.0
                    duration: 140
                    easing.type: Easing.OutCubic
                }
            }

            Rectangle {
                id: cardRect
                x: 0
                y: animHost.animY
                width: 360
                height: contentCol.implicitHeight + 32
                radius: 12
                color: Qt.rgba(20 / 255, 22 / 255, 28 / 255, 0.90)
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.08)
                opacity: animHost.animOpacity
                clip: true

                // Inset top highlight: 1px white @ 5%
                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.leftMargin: 1
                    anchors.rightMargin: 1
                    anchors.topMargin: 1
                    height: 1
                    color: Qt.rgba(1, 1, 1, 0.05)
                }

                Column {
                    id: contentCol
                    x: 18
                    y: 16
                    width: parent.width - 36
                    spacing: 6

                    // Header row: APP NAME uppercase left, NOW right
                    RowLayout {
                        width: parent.width
                        height: 11

                        Text {
                            text: root.appName
                            color: "#858076"
                            font.family: "IBM Plex Mono"
                            font.weight: Font.Medium
                            font.pointSize: 7.875
                            font.letterSpacing: 1.47
                            Layout.alignment: Qt.AlignVCenter
                        }
                        Item { Layout.fillWidth: true }
                        Text {
                            text: "NOW"
                            color: "#858076"
                            font.family: "IBM Plex Mono"
                            font.weight: Font.Medium
                            font.pointSize: 7.875
                            font.letterSpacing: 1.47
                            Layout.alignment: Qt.AlignVCenter
                        }
                    }

                    // Title: Plex Sans 500 14px line-height 1.3 #e7e2d7
                    Text {
                        visible: root.titleText.length > 0
                        width: parent.width
                        text: root.titleText
                        color: "#e7e2d7"
                        font.family: "IBM Plex Sans"
                        font.weight: Font.Medium
                        font.pixelSize: 14
                        lineHeight: 1.15
                        wrapMode: Text.Wrap
                    }

                    // Body: Plex Mono 400 12.5px line-height 1.4 #b9b3a7
                    Text {
                        visible: root.bodyText.length > 0
                        width: parent.width
                        text: root.bodyText
                        color: "#b9b3a7"
                        font.family: "IBM Plex Mono"
                        font.weight: Font.Normal
                        font.pointSize: 9.375
                        lineHeight: 1.25
                        wrapMode: Text.Wrap
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.dismiss()
                }
            }
        }
    }
}
