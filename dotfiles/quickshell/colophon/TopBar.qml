import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import Quickshell.Services.Mpris

PanelWindow {
    id: barWin

    required property var niri
    required property var stats
    required property var sys
    required property string activeOverlay
    required property int unreadCount
    signal toggleLauncher()
    signal toggleSettings()

    WlrLayershell.namespace: "colophon-bar"
    WlrLayershell.layer: WlrLayer.Top
    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: 36
    exclusiveZone: 36
    color: "transparent"

    readonly property string outputName: barWin.screen ? barWin.screen.name : ""
    readonly property var screenWorkspaces: {
        void niri.refreshCounter;
        return niri.workspacesForOutput(outputName);
    }
    readonly property var activeWs: {
        void niri.refreshCounter;
        return niri.activeWorkspaceForOutput(outputName);
    }
    readonly property var activeColumns: {
        void niri.refreshCounter;
        return activeWs ? niri.columnsForWorkspace(activeWs.id) : [];
    }
    readonly property var focusedWin: {
        void niri.refreshCounter;
        return niri.focusedWindowForWorkspace(activeWs);
    }
    readonly property bool hasWindows: activeColumns.length > 0 || focusedWin !== null
    readonly property string colPosStr: {
        if (activeColumns.length === 0) return "";
        let fIdx = 1;
        for (let i = 0; i < activeColumns.length; i++) {
            if (activeColumns[i].dist === 0) {
                fIdx = i + 1;
                break;
            }
        }
        return fIdx + "/" + activeColumns.length;
    }
    readonly property int litVolBars: {
        const v = sys ? sys.sinkVol : 0;
        if (v <= 0) return 0;
        if (v <= 25) return 1;
        if (v <= 50) return 2;
        if (v <= 75) return 3;
        return 4;
    }

    readonly property var activePlayer: {
        const players = Mpris.players.values;
        if (!players || players.length === 0) return null;
        for (let i = 0; i < players.length; i++) {
            if (players[i].playbackState === MprisPlaybackState.Playing) return players[i];
        }
        for (let i = 0; i < players.length; i++) {
            if (players[i].playbackState === MprisPlaybackState.Paused) return players[i];
        }
        return null;
    }
    readonly property bool hasMedia: activePlayer !== null
    readonly property bool isPlaying: activePlayer !== null && activePlayer.playbackState === MprisPlaybackState.Playing
    readonly property string mediaLabel: {
        if (!activePlayer) return "";
        const title = (activePlayer.trackTitle || "").trim();
        const artist = (activePlayer.trackArtist || "").trim();
        if (title.length > 0) return title;
        if (artist.length > 0) return artist;
        const id = (activePlayer.identity || activePlayer.desktopEntry || "").trim();
        return id.length > 0 ? id : "Media";
    }

    readonly property bool hasBattery: sys ? sys.hasBattery : false
    readonly property int batteryPct: sys ? sys.batteryPct : 0
    readonly property bool batteryCharging: sys ? sys.batteryCharging : false

    property string dateStr: ""
    property string timeStr: ""

    function updateClock() {
        const now = new Date();
        const days = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];
        const months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
        dateStr = days[now.getDay()] + " " + now.getDate() + " " + months[now.getMonth()];
        const hh = String(now.getHours()).padStart(2, "0");
        const mm = String(now.getMinutes()).padStart(2, "0");
        timeStr = hh + ":" + mm;
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: barWin.updateClock()
    }

    Process { id: volProc }

    function adjustVolume(deltaY) {
        if (deltaY > 0) {
            volProc.command = ["wpctl", "set-volume", "-l", "1.0", "@DEFAULT_AUDIO_SINK@", "5%+"];
            volProc.running = true;
            if (sys) sys.refresh();
        } else if (deltaY < 0) {
            volProc.command = ["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", "5%-"];
            volProc.running = true;
            if (sys) sys.refresh();
        }
    }

    function rectOf(item) {
        if (!item) return null;
        const p = item.mapToItem(frameRect, 0, 0);
        return {
            x: Math.round(p.x * 100) / 100,
            y: Math.round(p.y * 100) / 100,
            w: Math.round(item.width * 100) / 100,
            h: Math.round(item.height * 100) / 100
        };
    }

    function inspectMetrics() {
        return {
            level: 2,
            output: outputName,
            frame: rectOf(frameRect),
            launcherBtn: rectOf(launcherBtn),
            clockBtn: rectOf(clockBtn),
            clockRightEdge: Math.round((rectOf(clockBtn).x + rectOf(clockBtn).w) * 100) / 100,
            hasMedia: hasMedia,
            hasBattery: sys ? sys.hasBattery : false,
            batteryPct: sys ? sys.batteryPct : 0,
            batteryStatus: sys ? sys.batteryStatus : "",
            litVolBars: litVolBars,
            colPosStr: colPosStr
        };
    }

    // Level 2 Frame: height 36, rgba(12,14,18,0.52), padding 0 8px, border-bottom 1px white@7%, top inset 1px white@4%
    Rectangle {
        id: frameRect
        anchors.fill: parent
        color: Qt.rgba(12 / 255, 14 / 255, 18 / 255, 0.52)

        // Inset top highlight 1px white @ 4%
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            height: 1
            color: Qt.rgba(1, 1, 1, 0.04)
        }

        // Bottom hairline 1px white @ 7%
        Rectangle {
            id: bottomBorder
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: 1
            color: Qt.rgba(1, 1, 1, 0.07)
        }

        // Content area: padding 0 8px
        RowLayout {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: bottomBorder.top
            anchors.leftMargin: 8
            anchors.rightMargin: 8
            spacing: 0

            // LEFT GROUP (flex: 1, gap 10)
            Item {
                Layout.fillWidth: true
                Layout.preferredWidth: 0
                Layout.fillHeight: true

                Row {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 10

                    // a) Launcher button "λ": 32x26, radius 7
                    Rectangle {
                        id: launcherBtn
                        width: 32
                        height: 26
                        radius: 7
                        anchors.verticalCenter: parent.verticalCenter
                        color: barWin.activeOverlay === "launcher"
                            ? Qt.rgba(134 / 255, 181 / 255, 168 / 255, 0.16)
                            : (lamMouse.containsMouse
                                ? Qt.rgba(134 / 255, 181 / 255, 168 / 255, 0.12)
                                : "transparent")

                        Text {
                            text: "λ"
                            color: "#86b5a8"
                            font.family: "Noto Serif"
                            font.italic: true
                            font.weight: Font.Normal
                            font.pixelSize: 21
                            height: 21
                            verticalAlignment: Text.AlignVCenter
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.verticalCenterOffset: -3.5
                        }

                        MouseArea {
                            id: lamMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: barWin.toggleLauncher()
                        }
                    }

                    // b) Workspaces (gap 1, active expands to show column bars, NO underline)
                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 1

                        Repeater {
                            model: barWin.screenWorkspaces

                            delegate: Rectangle {
                                id: wsBtn
                                required property var modelData
                                readonly property bool showBars: modelData.isActive && barWin.activeColumns.length > 0
                                width: Math.max(28, wsContentRow.implicitWidth + 14)
                                height: 26
                                radius: 7
                                anchors.verticalCenter: parent.verticalCenter
                                color: (modelData.isActive || wsMouse.containsMouse)
                                    ? Qt.rgba(1, 1, 1, 0.06)
                                    : "transparent"

                                Row {
                                    id: wsContentRow
                                    anchors.centerIn: parent
                                    spacing: 8

                                    Text {
                                        text: wsBtn.modelData.label
                                        color: wsBtn.modelData.isActive
                                            ? "#e7e2d7"
                                            : (wsBtn.modelData.isOccupied ? "#858076" : "#3f414a")
                                        font.family: "Newsreader"
                                        font.weight: Font.Normal
                                        font.pixelSize: 15
                                        font.variableAxes: ({ "opsz": 15 })
                                        height: 15
                                        verticalAlignment: Text.AlignVCenter
                                        anchors.verticalCenter: parent.verticalCenter
                                        anchors.verticalCenterOffset: -0.5
                                    }

                                    Row {
                                        visible: wsBtn.showBars
                                        anchors.verticalCenter: parent.verticalCenter
                                        spacing: 2

                                        Repeater {
                                            model: wsBtn.showBars ? barWin.activeColumns : []
                                            delegate: Rectangle {
                                                required property var modelData
                                                width: Math.max(8, Math.round(modelData.tileWidth / 65.0))
                                                height: 6
                                                radius: 2
                                                color: modelData.dist === 0
                                                    ? "#86b5a8"
                                                    : (modelData.dist === 1
                                                        ? Qt.rgba(231 / 255, 226 / 255, 215 / 255, 0.28)
                                                        : Qt.rgba(231 / 255, 226 / 255, 215 / 255, 0.14))
                                            }
                                        }
                                    }
                                }

                                // Urgent dot on non-active workspace: 4x4 #d48a7c at top 4, right 3
                                Rectangle {
                                    visible: wsBtn.modelData.isUrgent && !wsBtn.modelData.isActive
                                    width: 4
                                    height: 4
                                    radius: 2
                                    color: "#d48a7c"
                                    anchors.top: parent.top
                                    anchors.right: parent.right
                                    anchors.topMargin: 4
                                    anchors.rightMargin: 3
                                }

                                MouseArea {
                                    id: wsMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: barWin.niri.focusWorkspace(wsBtn.modelData.idx)
                                }
                            }
                        }
                    }
                }
            }

            // CENTER TITLE (flex: none, gap 10, only when workspace has windows)
            Row {
                visible: barWin.hasWindows && barWin.focusedWin !== null
                Layout.fillWidth: false
                Layout.alignment: Qt.AlignVCenter
                spacing: 10

                // 18x18 glass monogram tile
                Rectangle {
                    width: 18
                    height: 18
                    radius: 5
                    anchors.verticalCenter: parent.verticalCenter
                    border.width: 1
                    border.color: Qt.rgba(1, 1, 1, 0.12)
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.08) }
                        GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.01) }
                    }

                    Text {
                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: -0.5
                        text: barWin.focusedWin && barWin.focusedWin.app_id
                            ? barWin.focusedWin.app_id[0].toLowerCase()
                            : "·"
                        color: "#b9b3a7"
                        font.family: "Newsreader"
                        font.italic: true
                        font.weight: Font.Normal
                        font.pixelSize: 12
                        font.variableAxes: ({ "opsz": 12 })
                    }
                }

                Text {
                    text: barWin.focusedWin ? (barWin.focusedWin.app_id || "") : ""
                    color: "#858076"
                    font.family: "IBM Plex Sans"
                    font.weight: Font.Normal
                    font.pixelSize: 13
                    anchors.verticalCenter: parent.verticalCenter
                }

                Text {
                    text: barWin.focusedWin ? (barWin.focusedWin.title || "") : ""
                    color: "#d9d3c7"
                    font.family: "IBM Plex Sans"
                    font.weight: Font.Normal
                    font.pixelSize: 13
                    elide: Text.ElideRight
                    maximumLineCount: 1
                    width: Math.min(implicitWidth, 440)
                    anchors.verticalCenter: parent.verticalCenter
                }

                Text {
                    visible: barWin.colPosStr.length > 0
                    text: barWin.colPosStr
                    color: "#5a5750"
                    font.family: "IBM Plex Mono"
                    font.weight: Font.Normal
                    font.pixelSize: 11
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            // RIGHT GROUP (flex: 1, justify end, gap 10)
            Item {
                Layout.fillWidth: true
                Layout.preferredWidth: 0
                Layout.fillHeight: true

                Row {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 10

                    // Readings: Plex Mono 11.5px, gap 14, pad 0 6
                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        leftPadding: 6
                        rightPadding: 6
                        spacing: 14

                        Row {
                            Text {
                                text: barWin.stats.cpuPercent + "%"
                                color: "#b9b3a7"
                                font.family: "IBM Plex Mono"
                                font.pointSize: 8.625
                            }
                            Text {
                                text: " cpu"
                                color: "#5a5750"
                                font.family: "IBM Plex Mono"
                                font.pointSize: 8.625
                            }
                        }

                        Row {
                            visible: barWin.stats.hasGpuTemp
                            Text {
                                text: barWin.stats.gpuTemp + "°"
                                color: "#b9b3a7"
                                font.family: "IBM Plex Mono"
                                font.pointSize: 8.625
                            }
                            Text {
                                text: " gpu"
                                color: "#5a5750"
                                font.family: "IBM Plex Mono"
                                font.pointSize: 8.625
                            }
                        }
                    }

                    // 1x14 divider
                    Rectangle {
                        width: 1
                        height: 14
                        anchors.verticalCenter: parent.verticalCenter
                        color: Qt.rgba(1, 1, 1, 0.08)
                    }

                    // Media shortcut pill (MPRIS: YouTube, music, video — click to play/pause)
                    Rectangle {
                        id: mediaBtn
                        visible: barWin.hasMedia
                        height: 26
                        width: mediaInnerRow.implicitWidth + 18
                        radius: 7
                        anchors.verticalCenter: parent.verticalCenter
                        border.width: 1
                        color: mediaMouse.containsMouse
                            ? Qt.rgba(1, 1, 1, 0.06)
                            : (barWin.isPlaying
                                ? Qt.rgba(134 / 255, 181 / 255, 168 / 255, 0.08)
                                : "transparent")
                        border.color: barWin.isPlaying
                            ? Qt.rgba(134 / 255, 181 / 255, 168 / 255, 0.24)
                            : Qt.rgba(1, 1, 1, 0.07)

                        Row {
                            id: mediaInnerRow
                            anchors.centerIn: parent
                            spacing: 7

                            // Pause bars when playing, minimal play glyph when paused
                            Item {
                                width: 10
                                height: 10
                                anchors.verticalCenter: parent.verticalCenter

                                Row {
                                    visible: barWin.isPlaying
                                    anchors.centerIn: parent
                                    spacing: 2.5

                                    Rectangle {
                                        width: 2
                                        height: 8
                                        radius: 1
                                        color: "#86b5a8"
                                    }
                                    Rectangle {
                                        width: 2
                                        height: 8
                                        radius: 1
                                        color: "#86b5a8"
                                    }
                                }

                                Text {
                                    visible: !barWin.isPlaying
                                    anchors.centerIn: parent
                                    anchors.verticalCenterOffset: -0.5
                                    text: "▸"
                                    color: mediaMouse.containsMouse ? "#e7e2d7" : "#858076"
                                    font.family: "IBM Plex Sans"
                                    font.pixelSize: 13
                                }
                            }

                            Text {
                                text: barWin.mediaLabel
                                color: (barWin.isPlaying || mediaMouse.containsMouse) ? "#e7e2d7" : "#858076"
                                font.family: "IBM Plex Sans"
                                font.weight: Font.Normal
                                font.pixelSize: 12
                                elide: Text.ElideRight
                                maximumLineCount: 1
                                width: Math.min(implicitWidth, 190)
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }

                        MouseArea {
                            id: mediaMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: mouse => {
                                if (!barWin.activePlayer) return;
                                if (mouse.button === Qt.RightButton) {
                                    if (barWin.activePlayer.canGoNext) barWin.activePlayer.next();
                                } else if (mouse.button === Qt.MiddleButton) {
                                    if (barWin.activePlayer.canGoPrevious) barWin.activePlayer.previous();
                                } else {
                                    barWin.activePlayer.togglePlaying();
                                }
                            }
                        }
                    }

                    // Second divider (only when media is active)
                    Rectangle {
                        visible: barWin.hasMedia
                        width: 1
                        height: 14
                        anchors.verticalCenter: parent.verticalCenter
                        color: Qt.rgba(1, 1, 1, 0.08)
                    }

                    // Battery indicator: left of the clock, only when detected.
                    // Verdigris while charging, warning tint when nearly
                    // empty, parchment while discharging.
                    Row {
                        visible: barWin.hasBattery
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 6

                        Item {
                            width: 24
                            height: 12
                            anchors.verticalCenter: parent.verticalCenter

                            Rectangle {
                                width: 20
                                height: 11
                                radius: 3
                                border.width: 1
                                border.color: "#858076"
                                color: "transparent"

                                Rectangle {
                                    anchors.left: parent.left
                                    anchors.leftMargin: 2
                                    anchors.verticalCenter: parent.verticalCenter
                                    height: 5
                                    radius: 1.5
                                    width: Math.max(0, Math.round(16 * barWin.batteryPct / 100))
                                    color: barWin.batteryCharging
                                        ? "#86b5a8"
                                        : (barWin.batteryPct <= 20 ? "#d48a7c" : "#b9b3a7")
                                }
                            }

                            Rectangle {
                                x: 21
                                anchors.verticalCenter: parent.verticalCenter
                                width: 2
                                height: 5
                                radius: 1
                                color: "#858076"
                            }
                        }

                        Text {
                            text: barWin.batteryPct + "%"
                            color: barWin.batteryCharging ? "#86b5a8" : "#b9b3a7"
                            font.family: "IBM Plex Mono"
                            font.pointSize: 8.625
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }

                    // Battery/clock divider (only when a battery is detected)
                    Rectangle {
                        visible: barWin.hasBattery
                        width: 1
                        height: 14
                        anchors.verticalCenter: parent.verticalCenter
                        color: Qt.rgba(1, 1, 1, 0.08)
                    }

                    // Clock button (height 26, radius 7, pad 0 10, gap 12): volume bars + eth + date + time
                    Rectangle {
                        id: clockBtn
                        height: 26
                        width: clockInnerRow.implicitWidth + 20
                        radius: 7
                        anchors.verticalCenter: parent.verticalCenter
                        color: barWin.activeOverlay === "settings"
                            ? Qt.rgba(1, 1, 1, 0.08)
                            : (clockMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.06) : "transparent")

                        Row {
                            id: clockInnerRow
                            anchors.centerIn: parent
                            spacing: 12

                            // Volume 4-bar glyph (2px wide, heights 4/6/8/10, gap 1.5)
                            Row {
                                anchors.verticalCenter: parent.verticalCenter
                                height: 10
                                spacing: 1.5

                                Repeater {
                                    model: [4, 6, 8, 10]
                                    delegate: Rectangle {
                                        required property int modelData
                                        required property int index
                                        width: 2
                                        height: modelData
                                        radius: 1
                                        anchors.bottom: parent.bottom
                                        color: (index < barWin.litVolBars) ? "#b9b3a7" : "#3f414a"
                                    }
                                }
                            }

                            // Network dot + "eth"
                            Row {
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 5

                                Rectangle {
                                    width: 5
                                    height: 5
                                    radius: 2.5
                                    anchors.verticalCenter: parent.verticalCenter
                                    color: (barWin.sys && barWin.sys.ethOn) ? "#a3bf8b" : "#5a5750"
                                }

                                Text {
                                    text: "eth"
                                    color: "#858076"
                                    font.family: "IBM Plex Mono"
                                    font.pointSize: 8.625
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                            }

                            Text {
                                text: barWin.dateStr
                                color: "#858076"
                                font.family: "IBM Plex Sans"
                                font.weight: Font.Normal
                                font.pixelSize: 13
                                anchors.verticalCenter: parent.verticalCenter
                            }

                            Text {
                                text: barWin.timeStr
                                color: "#e7e2d7"
                                font.family: "Newsreader"
                                font.weight: Font.Normal
                                font.pixelSize: 17
                                font.variableAxes: ({ "opsz": 17 })
                                font.features: ({ "lnum": 1 })
                                height: 17
                                verticalAlignment: Text.AlignVCenter
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.verticalCenterOffset: -1.5
                            }

                            Rectangle {
                                visible: barWin.unreadCount > 0
                                width: 5
                                height: 5
                                radius: 2.5
                                color: "#86b5a8"
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }

                        MouseArea {
                            id: clockMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: barWin.toggleSettings()
                            onWheel: wheel => barWin.adjustVolume(wheel.angleDelta.y)
                        }
                    }
                }
            }
        }
    }
}
