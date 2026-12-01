import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: readoutWin

    required property var sys

    WlrLayershell.namespace: "colophon-readout"
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusiveZone: -1
    anchors {
        left: true
        bottom: true
    }
    margins.left: 152
    margins.bottom: 64
    implicitWidth: Math.max(260, Math.ceil(mainCol.implicitWidth))
    implicitHeight: Math.max(120, Math.ceil(mainCol.implicitHeight))
    color: "transparent"

    function inspectMetrics() {
        return {
            output: readoutWin.screen ? readoutWin.screen.name : "",
            width: readoutWin.implicitWidth,
            height: readoutWin.implicitHeight,
            marginLeft: readoutWin.margins.left,
            marginBottom: readoutWin.margins.bottom,
            hostname: sys.hostname
        };
    }

    Column {
        id: mainCol
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        spacing: 10

        Text {
            text: "COLOPHON"
            color: Qt.rgba(134 / 255, 181 / 255, 168 / 255, 0.75)
            font.family: "IBM Plex Mono"
            font.weight: Font.Medium
            font.pixelSize: 11
            font.letterSpacing: 1.76
            height: 11
            verticalAlignment: Text.AlignVCenter
        }

        Text {
            text: readoutWin.sys.hostname
            color: Qt.rgba(231 / 255, 226 / 255, 215 / 255, 0.82)
            font.family: "Newsreader"
            font.italic: true
            font.weight: Font.Normal
            font.pixelSize: 30
            font.variableAxes: ({ "opsz": 30 })
            height: 30
            verticalAlignment: Text.AlignVCenter
        }

        Column {
            spacing: 5

            Text {
                text: readoutWin.sys.osShort + " · linux " + readoutWin.sys.kernel
                color: Qt.rgba(185 / 255, 179 / 255, 167 / 255, 0.62)
                font.family: "IBM Plex Mono"
                font.weight: Font.Normal
                font.pointSize: 9.375
                height: 17
                verticalAlignment: Text.AlignVCenter
            }

            Text {
                text: "niri 26.04 · quickshell · fish"
                color: Qt.rgba(185 / 255, 179 / 255, 167 / 255, 0.62)
                font.family: "IBM Plex Mono"
                font.weight: Font.Normal
                font.pointSize: 9.375
                height: 17
                verticalAlignment: Text.AlignVCenter
            }

            Text {
                text: readoutWin.sys.gpuName + " · " + readoutWin.sys.gpuTemp + "°c"
                color: Qt.rgba(185 / 255, 179 / 255, 167 / 255, 0.62)
                font.family: "IBM Plex Mono"
                font.weight: Font.Normal
                font.pointSize: 9.375
                height: 17
                verticalAlignment: Text.AlignVCenter
            }

            Text {
                text: readoutWin.sys.uptimeLong
                color: Qt.rgba(185 / 255, 179 / 255, 167 / 255, 0.62)
                font.family: "IBM Plex Mono"
                font.weight: Font.Normal
                font.pointSize: 9.375
                height: 17
                verticalAlignment: Text.AlignVCenter
            }
        }
    }
}
