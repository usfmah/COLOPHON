import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.SystemTray

Scope {
    id: root

    required property var screen
    required property bool open
    required property var sys
    required property var stats
    signal closeRequested()

    property string timeStr: ""

    function updateClock() {
        const now = new Date();
        timeStr = String(now.getHours()).padStart(2, "0") + ":" + String(now.getMinutes()).padStart(2, "0");
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.updateClock()
    }

    onOpenChanged: {
        if (open) {
            sys.refresh();
            openAnim.restart();
            keyHost.forceActiveFocus();
        }
    }

    function inspectMetrics() {
        return {
            open: root.open,
            panelWidth: panelRect.width,
            panelHeight: panelRect.height,
            panelRadius: panelRect.radius,
            hostname: sys.hostname,
            ethSub: sys.ethSub,
            btSub: sys.btSub,
            sink: sys.sinkName + " · " + sys.sinkVol + "%",
            source: sys.sourceName + " · " + sys.sourceVol + "%",
            powerProfile: sys.powerProfile
        };
    }

    // Transparent click-outside catcher below y=36
    PanelWindow {
        id: catchWin
        screen: root.screen
        visible: root.open
        WlrLayershell.namespace: "colophon-catch"
        WlrLayershell.layer: WlrLayer.Top
        exclusiveZone: -1
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        margins.top: 36
        color: "transparent"

        MouseArea {
            anchors.fill: parent
            onClicked: root.closeRequested()
        }
    }

    // Blurred Quick Settings panel: right 10, top 46, width 384, padding 20, gap 18, radius 14
    PanelWindow {
        id: panelWin
        screen: root.screen
        visible: root.open
        WlrLayershell.namespace: "colophon-settings"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
        exclusiveZone: -1
        anchors {
            top: true
            right: true
        }
        margins.top: 46
        margins.right: 10
        implicitWidth: 384
        implicitHeight: Math.max(200, Math.round(mainCol.implicitHeight + 40))
        color: "transparent"

        Item {
            id: keyHost
            anchors.fill: parent
            focus: true
            Keys.onEscapePressed: root.closeRequested()

            property real animOpacity: 1.0
            property real animY: 0.0

            ParallelAnimation {
                id: openAnim
                NumberAnimation {
                    target: keyHost
                    property: "animOpacity"
                    from: 0.0
                    to: 1.0
                    duration: 140
                    easing.type: Easing.OutCubic
                }
                NumberAnimation {
                    target: keyHost
                    property: "animY"
                    from: -6.0
                    to: 0.0
                    duration: 140
                    easing.type: Easing.OutCubic
                }
            }

            Rectangle {
                id: panelRect
                x: 0
                y: keyHost.animY
                width: 384
                height: mainCol.implicitHeight + 40
                radius: 14
                color: Qt.rgba(19 / 255, 21 / 255, 27 / 255, 0.93)
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.08)
                opacity: keyHost.animOpacity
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
                    id: mainCol
                    x: 20
                    y: 20
                    width: parent.width - 40
                    spacing: 18

                    // 1. Header: hostname italic 26px + os/uptime mono 11.5px; right clock 30px
                    RowLayout {
                        width: parent.width

                        Column {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignBottom
                            spacing: 6

                            Text {
                                text: root.sys.hostname
                                color: "#e7e2d7"
                                font.family: "Newsreader"
                                font.italic: true
                                font.weight: Font.Normal
                                font.pixelSize: 26
                                font.variableAxes: ({ "opsz": 26 })
                                height: 26
                                verticalAlignment: Text.AlignVCenter
                            }

                            Text {
                                text: root.sys.osShort + " · " + root.sys.uptimeShort
                                color: "#858076"
                                font.family: "IBM Plex Mono"
                                font.weight: Font.Normal
                                font.pointSize: 8.625
                                height: 12
                                verticalAlignment: Text.AlignVCenter
                            }
                        }

                        Text {
                            Layout.alignment: Qt.AlignBottom
                            text: root.timeStr
                            color: "#e7e2d7"
                            font.family: "Newsreader"
                            font.weight: Font.Normal
                            font.pixelSize: 30
                            font.variableAxes: ({ "opsz": 30 })
                            font.features: ({ "lnum": 1 })
                            height: 30
                            verticalAlignment: Text.AlignVCenter
                        }
                    }

                    // 2. 2x2 Toggles (gap 8, height 62, pad 0 14, radius 10)
                    GridLayout {
                        width: parent.width
                        columns: 2
                        columnSpacing: 8
                        rowSpacing: 8

                        Repeater {
                            model: [
                                {
                                    label: "Ethernet",
                                    sub: root.sys.ethSub,
                                    on: root.sys.ethOn,
                                    act: () => root.sys.toggleEth()
                                },
                                {
                                    label: "Bluetooth",
                                    sub: root.sys.btSub,
                                    on: root.sys.btOn,
                                    act: () => root.sys.toggleBt()
                                },
                                {
                                    label: "Do not disturb",
                                    sub: root.sys.dndOn ? "on" : "off",
                                    on: root.sys.dndOn,
                                    act: () => root.sys.toggleDnd()
                                },
                                {
                                    label: "Night light",
                                    sub: root.sys.nightLightOn ? "until 07:00" : "off",
                                    on: root.sys.nightLightOn,
                                    act: () => root.sys.toggleNightLight()
                                }
                            ]

                            delegate: Rectangle {
                                required property var modelData
                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                height: 62
                                radius: 10
                                border.width: 1
                                color: modelData.on
                                    ? Qt.rgba(134 / 255, 181 / 255, 168 / 255, 0.13)
                                    : Qt.rgba(1, 1, 1, 0.03)
                                border.color: modelData.on
                                    ? Qt.rgba(134 / 255, 181 / 255, 168 / 255, 0.38)
                                    : Qt.rgba(1, 1, 1, 0.07)

                                Column {
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.leftMargin: 14
                                    anchors.rightMargin: 14
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 5

                                    Text {
                                        text: modelData.label
                                        color: modelData.on ? "#e7e2d7" : "#b9b3a7"
                                        font.family: "IBM Plex Sans"
                                        font.weight: Font.Medium
                                        font.pointSize: 10.125
                                    }

                                    Text {
                                        text: modelData.sub
                                        color: modelData.on ? "#86b5a8" : "#5a5750"
                                        font.family: "IBM Plex Mono"
                                        font.weight: Font.Normal
                                        font.pointSize: 8.625
                                        elide: Text.ElideRight
                                        width: parent.width
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: modelData.act()
                                }
                            }
                        }
                    }

                    // 3. Output & Input Sliders (gap 14 between, gap 8 inside)
                    Column {
                        width: parent.width
                        spacing: 14

                        // Output slider
                        Column {
                            width: parent.width
                            spacing: 8

                            RowLayout {
                                width: parent.width
                                height: 13
                                Text {
                                    text: "Output"
                                    color: "#b9b3a7"
                                    font.family: "IBM Plex Sans"
                                    font.weight: Font.Normal
                                    font.pixelSize: 13
                                    Layout.alignment: Qt.AlignVCenter
                                }
                                Item { Layout.fillWidth: true }
                                Text {
                                    text: root.sys.sinkName + " · " + root.sys.sinkVol + "%"
                                    color: "#858076"
                                    font.family: "IBM Plex Mono"
                                    font.weight: Font.Normal
                                    font.pointSize: 8.625
                                    Layout.alignment: Qt.AlignVCenter
                                }
                            }

                            Item {
                                id: outSlider
                                width: parent.width
                                height: 18

                                Rectangle {
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    height: 4
                                    radius: 2
                                    color: Qt.rgba(1, 1, 1, 0.08)
                                }
                                Rectangle {
                                    anchors.left: parent.left
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: Math.max(0, Math.min(parent.width, parent.width * (root.sys.sinkVol / 100.0)))
                                    height: 4
                                    radius: 2
                                    color: "#86b5a8"
                                }
                                Rectangle {
                                    x: Math.max(0, Math.min(parent.width - 14, parent.width * (root.sys.sinkVol / 100.0) - 7))
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 14
                                    height: 14
                                    radius: 7
                                    color: "#e7e2d7"
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onPressed: mouse => root.sys.setSinkVolume((mouse.x / parent.width) * 100)
                                    onPositionChanged: mouse => {
                                        if (pressed) root.sys.setSinkVolume((mouse.x / parent.width) * 100);
                                    }
                                }
                            }
                        }

                        // Input slider
                        Column {
                            width: parent.width
                            spacing: 8

                            RowLayout {
                                width: parent.width
                                height: 13
                                Text {
                                    text: "Input"
                                    color: "#b9b3a7"
                                    font.family: "IBM Plex Sans"
                                    font.weight: Font.Normal
                                    font.pixelSize: 13
                                    Layout.alignment: Qt.AlignVCenter
                                }
                                Item { Layout.fillWidth: true }
                                Text {
                                    text: root.sys.sourceName + " · " + root.sys.sourceVol + "%"
                                    color: "#858076"
                                    font.family: "IBM Plex Mono"
                                    font.weight: Font.Normal
                                    font.pointSize: 8.625
                                    Layout.alignment: Qt.AlignVCenter
                                }
                            }

                            Item {
                                id: inSlider
                                width: parent.width
                                height: 18

                                Rectangle {
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    height: 4
                                    radius: 2
                                    color: Qt.rgba(1, 1, 1, 0.08)
                                }
                                Rectangle {
                                    anchors.left: parent.left
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: Math.max(0, Math.min(parent.width, parent.width * (root.sys.sourceVol / 100.0)))
                                    height: 4
                                    radius: 2
                                    color: "#86b5a8"
                                }
                                Rectangle {
                                    x: Math.max(0, Math.min(parent.width - 14, parent.width * (root.sys.sourceVol / 100.0) - 7))
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 14
                                    height: 14
                                    radius: 7
                                    color: "#e7e2d7"
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onPressed: mouse => root.sys.setSourceVolume((mouse.x / parent.width) * 100)
                                    onPositionChanged: mouse => {
                                        if (pressed) root.sys.setSourceVolume((mouse.x / parent.width) * 100);
                                    }
                                }
                            }
                        }
                    }

                    // 4. Power profile segmented control
                    Rectangle {
                        width: parent.width
                        height: 38
                        radius: 9
                        color: Qt.rgba(1, 1, 1, 0.04)
                        border.width: 1
                        border.color: Qt.rgba(1, 1, 1, 0.05)

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 3
                            spacing: 3

                            Repeater {
                                model: [
                                    { label: "Quiet", key: "power-saver" },
                                    { label: "Balanced", key: "balanced" },
                                    { label: "Performance", key: "performance" }
                                ]

                                delegate: Rectangle {
                                    required property var modelData
                                    readonly property bool active: root.sys.powerProfile === modelData.key
                                    Layout.fillWidth: true
                                    Layout.preferredWidth: 1
                                    height: 30
                                    radius: 7
                                    color: active ? Qt.rgba(1, 1, 1, 0.09) : "transparent"

                                    Text {
                                        anchors.centerIn: parent
                                        text: modelData.label
                                        color: active ? "#e7e2d7" : "#858076"
                                        font.family: "IBM Plex Sans"
                                        font.weight: Font.Medium
                                        font.pointSize: 9.375
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.sys.setPowerProfile(modelData.key)
                                    }
                                }
                            }
                        }
                    }

                    // 4b. System Tray apps (moved from TopBar — outline geometric glyphs + label)
                    Item {
                        visible: SystemTray.items.values.length > 0
                        width: parent.width
                        implicitHeight: visible ? (trayFlow.implicitHeight + 16) : 0

                        Rectangle {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            height: 1
                            color: Qt.rgba(1, 1, 1, 0.06)
                        }

                        Row {
                            id: trayHeaderRow
                            y: 16
                            width: parent.width
                            spacing: 12

                            Text {
                                width: 44
                                height: 26
                                verticalAlignment: Text.AlignVCenter
                                text: "tray"
                                color: "#5a5750"
                                font.family: "IBM Plex Mono"
                                font.weight: Font.Normal
                                font.pixelSize: 12
                            }

                            Flow {
                                id: trayFlow
                                width: parent.width - 56
                                spacing: 6

                                Repeater {
                                    model: SystemTray.items.values

                                    delegate: Rectangle {
                                        id: trayItemBtn
                                        required property var modelData
                                        required property int index
                                        height: 26
                                        width: Math.min(trayItemRow.implicitWidth + 16, trayFlow.width)
                                        radius: 7
                                        border.width: 1
                                        border.color: trayItemMouse.containsMouse
                                            ? Qt.rgba(1, 1, 1, 0.14)
                                            : Qt.rgba(1, 1, 1, 0.07)
                                        color: trayItemMouse.containsMouse
                                            ? Qt.rgba(1, 1, 1, 0.06)
                                            : Qt.rgba(1, 1, 1, 0.025)

                                        Row {
                                            id: trayItemRow
                                            anchors.centerIn: parent
                                            spacing: 7

                                            // Monochrome single-weight 1.5px outline glyph (same Colophon shapes)
                                            Item {
                                                width: 12
                                                height: 12
                                                anchors.verticalCenter: parent.verticalCenter

                                                Rectangle {
                                                    anchors.centerIn: parent
                                                    width: (trayItemBtn.index % 3 === 2) ? 8 : 10
                                                    height: (trayItemBtn.index % 3 === 2) ? 8 : 10
                                                    radius: (trayItemBtn.index % 3 === 0) ? 5 : ((trayItemBtn.index % 3 === 1) ? 3 : 1)
                                                    rotation: (trayItemBtn.index % 3 === 2) ? 45 : 0
                                                    color: "transparent"
                                                    border.width: 1.5
                                                    border.color: trayItemMouse.containsMouse ? "#e7e2d7" : "#b9b3a7"
                                                }
                                            }

                                            Text {
                                                text: trayItemBtn.modelData.title || trayItemBtn.modelData.id || "app"
                                                color: trayItemMouse.containsMouse ? "#e7e2d7" : "#b9b3a7"
                                                font.family: "IBM Plex Sans"
                                                font.weight: Font.Normal
                                                font.pixelSize: 12
                                                elide: Text.ElideRight
                                                maximumLineCount: 1
                                                width: Math.min(implicitWidth, 96)
                                                anchors.verticalCenter: parent.verticalCenter
                                            }

                                            // Attention dot
                                            Rectangle {
                                                visible: trayItemBtn.modelData.status === Status.NeedsAttention
                                                width: 4
                                                height: 4
                                                radius: 2
                                                color: "#86b5a8"
                                                anchors.verticalCenter: parent.verticalCenter
                                            }
                                        }

                                        MouseArea {
                                            id: trayItemMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: mouse => {
                                                if (mouse.button === Qt.RightButton) {
                                                    trayItemBtn.modelData.secondaryActivate();
                                                } else {
                                                    trayItemBtn.modelData.activate();
                                                }
                                                root.closeRequested();
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // 5. Four hairline gauges (padding-top 16, border-top white@6%, gap 9)
                    Item {
                        width: parent.width
                        implicitHeight: gaugesCol.implicitHeight + 16

                        Rectangle {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            height: 1
                            color: Qt.rgba(1, 1, 1, 0.06)
                        }

                        Column {
                            id: gaugesCol
                            y: 16
                            width: parent.width
                            spacing: 9

                            Repeater {
                                model: [
                                    {
                                        label: "cpu",
                                        pct: root.stats.cpuPercent,
                                        val: root.stats.cpuPercent + "% · " + root.sys.cpuTemp + "°"
                                    },
                                    {
                                        label: "gpu",
                                        pct: root.sys.gpuPct,
                                        val: root.sys.gpuUsedM + "M · " + root.sys.gpuTemp + "°"
                                    },
                                    {
                                        label: "mem",
                                        pct: root.sys.memPct,
                                        val: root.sys.memUsedG + " / " + root.sys.memTotalG
                                    },
                                    {
                                        label: "disk",
                                        pct: root.sys.diskPct,
                                        val: root.sys.diskUsedG + " / " + root.sys.diskTotalG + "G"
                                    }
                                ]

                                delegate: RowLayout {
                                    required property var modelData
                                    width: gaugesCol.width
                                    height: 12
                                    spacing: 12

                                    Text {
                                        Layout.preferredWidth: 44
                                        Layout.alignment: Qt.AlignVCenter
                                        text: modelData.label
                                        color: "#5a5750"
                                        font.family: "IBM Plex Mono"
                                        font.weight: Font.Normal
                                        font.pixelSize: 12
                                    }

                                    Rectangle {
                                        Layout.fillWidth: true
                                        Layout.alignment: Qt.AlignVCenter
                                        height: 3
                                        radius: 2
                                        color: Qt.rgba(1, 1, 1, 0.07)

                                        Rectangle {
                                            width: Math.max(2, parent.width * (Math.max(0, Math.min(100, modelData.pct)) / 100.0))
                                            height: 3
                                            radius: 2
                                            color: "#b9b3a7"
                                        }
                                    }

                                    Text {
                                        Layout.preferredWidth: 120
                                        Layout.alignment: Qt.AlignVCenter
                                        horizontalAlignment: Text.AlignRight
                                        text: modelData.val
                                        color: "#b9b3a7"
                                        font.family: "IBM Plex Mono"
                                        font.weight: Font.Normal
                                        font.pixelSize: 12
                                    }
                                }
                            }
                        }
                    }

                    // 6. Bottom row: Lock, Suspend, Log out, Reboot, Power off
                    RowLayout {
                        width: parent.width
                        spacing: 6

                        Repeater {
                            model: [
                                { label: "Lock", key: "lock", danger: false },
                                { label: "Suspend", key: "suspend", danger: false },
                                { label: "Log out", key: "logout", danger: false },
                                { label: "Reboot", key: "reboot", danger: false },
                                { label: "Power off", key: "poweroff", danger: true }
                            ]

                            delegate: Rectangle {
                                id: actBtn
                                required property var modelData
                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                height: 32
                                radius: 8
                                border.width: 1
                                border.color: Qt.rgba(1, 1, 1, 0.07)
                                color: actMouse.containsMouse
                                    ? (modelData.danger
                                        ? Qt.rgba(212 / 255, 138 / 255, 124 / 255, 0.14)
                                        : Qt.rgba(1, 1, 1, 0.05))
                                    : "transparent"

                                Text {
                                    anchors.centerIn: parent
                                    text: modelData.label
                                    color: actMouse.containsMouse
                                        ? (modelData.danger ? "#d48a7c" : "#e7e2d7")
                                        : "#b9b3a7"
                                    font.family: "IBM Plex Sans"
                                    font.weight: Font.Normal
                                    font.pointSize: 9.375
                                }

                                MouseArea {
                                    id: actMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        root.closeRequested();
                                        root.sys.runSessionAction(modelData.key);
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
