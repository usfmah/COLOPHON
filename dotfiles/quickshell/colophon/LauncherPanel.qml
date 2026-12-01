import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

Scope {
    id: root

    required property var screen
    required property bool open
    required property var appService
    signal closeRequested()

    property string query: ""
    property int selectedIndex: 0
    property string launcherShortcutLabel: "Super `"

    onOpenChanged: {
        if (open) {
            selectedIndex = 0;
            openAnim.restart();
            focusTimer.restart();
        } else {
            query = "";
            selectedIndex = 0;
        }
    }

    Timer {
        id: focusTimer
        interval: 20
        repeat: false
        onTriggered: searchInput.forceActiveFocus()
    }

    function escapeHtml(s) {
        return String(s || "")
            .replace(/&/g, "&amp;")
            .replace(/</g, "&lt;")
            .replace(/>/g, "&gt;");
    }

    function highlightMatch(name, q) {
        const clean = String(name || "");
        const trimmed = String(q || "").trim();
        if (!trimmed || trimmed.startsWith(">") || trimmed.startsWith("=")) {
            return escapeHtml(clean);
        }
        const lower = clean.toLowerCase();
        const ql = trimmed.toLowerCase();
        const idx = lower.indexOf(ql);
        if (idx >= 0) {
            return "<span style='color:#f2ede2'>" + escapeHtml(clean.slice(0, idx))
                + "</span><span style='color:#86b5a8'>" + escapeHtml(clean.slice(idx, idx + ql.length))
                + "</span><span style='color:#f2ede2'>" + escapeHtml(clean.slice(idx + ql.length)) + "</span>";
        }
        // Subsequence highlight
        let out = "";
        let qi = 0;
        for (let i = 0; i < clean.length; i++) {
            if (qi < ql.length && lower[i] === ql[qi]) {
                out += "<span style='color:#86b5a8'>" + escapeHtml(clean[i]) + "</span>";
                qi++;
            } else {
                out += "<span style='color:#f2ede2'>" + escapeHtml(clean[i]) + "</span>";
            }
        }
        return out;
    }

    function evalMath(expr) {
        const s = String(expr || "").trim();
        if (!s) return null;
        if (!/^[0-9+\-*/().%\s^a-zA-Z,]+$/.test(s)) return null;
        try {
            const safe = s
                .replace(/\^/g, "**")
                .replace(/\bpi\b/gi, "Math.PI")
                .replace(/\be\b/g, "Math.E")
                .replace(/\b(sqrt|sin|cos|tan|abs|log|floor|ceil|round|pow)\b/g, "Math.$1");
            const fn = new Function("return (" + safe + ");");
            const v = fn();
            if (typeof v === "number" && isFinite(v)) {
                return Math.round(v * 1e10) / 1e10;
            }
        } catch (e) {}
        return null;
    }

    readonly property string trimmedQuery: query.trim()
    readonly property bool isCalcMode: trimmedQuery.startsWith("=")
    readonly property bool isFishMode: trimmedQuery.startsWith(">")

    readonly property string sectionLabel: {
        if (isCalcMode) return "CALCULATE";
        if (isFishMode) return "RUN IN FISH";
        return trimmedQuery ? "APPLICATIONS" : "RECENT";
    }

    readonly property var results: {
        const q = trimmedQuery;
        if (isCalcMode) {
            const expr = q.slice(1).trim();
            const val = evalMath(expr);
            if (val !== null) {
                return [{
                    kind: "calc",
                    initial: "=",
                    name: String(val),
                    nameHtml: escapeHtml(String(val)),
                    desc: expr + "  ·  press ↵ to copy",
                    key: "↵",
                    value: String(val)
                }];
            }
            return [];
        }
        if (isFishMode) {
            const cmd = q.slice(1).trim();
            if (!cmd) return [];
            return [{
                kind: "fish",
                initial: ">",
                name: cmd,
                nameHtml: escapeHtml(cmd),
                desc: "Run command in fish",
                key: "↵",
                cmd: cmd
            }];
        }
        const all = appService.apps || [];
        if (!q) {
            let out = [];
            for (let i = 0; i < Math.min(5, all.length); i++) {
                const a = all[i];
                out.push({
                    kind: "app",
                    app: a,
                    initial: a.initial,
                    name: a.name,
                    nameHtml: escapeHtml(a.name),
                    desc: a.desc || a.id,
                    key: a.key || ""
                });
            }
            return out;
        }
        const ql = q.toLowerCase();
        let matched = [];
        for (let i = 0; i < all.length; i++) {
            const a = all[i];
            const hay = (a.name + " " + (a.desc || "") + " " + a.id).toLowerCase();
            if (hay.indexOf(ql) >= 0) {
                matched.push({
                    kind: "app",
                    app: a,
                    initial: a.initial,
                    name: a.name,
                    nameHtml: highlightMatch(a.name, q),
                    desc: a.desc || a.id,
                    key: a.key || ""
                });
                if (matched.length >= 6) break;
            }
        }
        if (matched.length > 0) {
            matched.push({
                kind: "fish",
                initial: ">",
                name: q,
                nameHtml: "<span style='color:#86b5a8'>" + escapeHtml(q) + "</span>",
                desc: "Run in fish",
                key: "",
                cmd: q
            });
        }
        return matched;
    }

    function activateSelected() {
        if (results.length === 0) {
            if (trimmedQuery && !isCalcMode) {
                const cmd = isFishMode ? trimmedQuery.slice(1).trim() : trimmedQuery;
                if (cmd) appService.runInFish(cmd);
                root.closeRequested();
            }
            return;
        }
        const idx = Math.max(0, Math.min(selectedIndex, results.length - 1));
        activateItem(results[idx]);
    }

    function activateItem(item) {
        if (!item) return;
        if (item.kind === "app") {
            appService.launchApp(item.app);
        } else if (item.kind === "fish") {
            appService.runInFish(item.cmd);
        } else if (item.kind === "calc") {
            appService.copyText(item.value);
        }
        root.closeRequested();
    }

    function inspectMetrics() {
        return {
            open: root.open,
            query: root.query,
            panelWidth: panelRect.width,
            panelHeight: panelRect.height,
            panelRadius: panelRect.radius,
            inputRowHeight: inputRow.height,
            resultCount: results.length,
            sectionLabel: sectionLabel
        };
    }

    // 1. Dim backdrop from y=36 to bottom (click closes)
    PanelWindow {
        id: dimWin
        screen: root.screen
        visible: root.open
        WlrLayershell.namespace: "colophon-dim"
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

        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(6 / 255, 7 / 255, 9 / 255, 0.4)
            opacity: animHost.animOpacity

            MouseArea {
                anchors.fill: parent
                onClicked: root.closeRequested()
            }
        }
    }

    // 2. Blurred Launcher Panel (width 680, top 200, centered horizontally -> x=620 on 1920)
    PanelWindow {
        id: panelWin
        screen: root.screen
        visible: root.open
        WlrLayershell.namespace: "colophon-launcher"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        exclusiveZone: -1
        anchors {
            top: true
        }
        margins.top: 200
        implicitWidth: 680
        implicitHeight: Math.max(120, Math.round(mainCol.implicitHeight))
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
                id: panelRect
                x: 0
                y: animHost.animY
                width: 680
                implicitHeight: mainCol.implicitHeight
                height: implicitHeight
                radius: 14
                color: Qt.rgba(19 / 255, 21 / 255, 27 / 255, 0.92)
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
                    id: mainCol
                    width: parent.width

                    // Input row: height 64, padding 0 22, gap 14, border-bottom 1px white@6%
                    Item {
                        id: inputRow
                        width: parent.width
                        height: 64

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 22
                            anchors.rightMargin: 22
                            spacing: 14

                            Text {
                                text: "λ"
                                color: "#86b5a8"
                                font.family: "Noto Serif"
                                font.italic: true
                                font.weight: Font.Normal
                                font.pixelSize: 26
                                Layout.alignment: Qt.AlignVCenter
                                bottomPadding: 4
                            }

                            Item {
                                Layout.fillWidth: true
                                Layout.fillHeight: true

                                Text {
                                    visible: searchInput.text.length === 0
                                    text: "Applications, commands, or = to calculate"
                                    color: "#5a5750"
                                    font.family: "IBM Plex Sans"
                                    font.weight: Font.Normal
                                    font.pixelSize: 19
                                    anchors.left: parent.left
                                    anchors.verticalCenter: parent.verticalCenter
                                }

                                TextInput {
                                    id: searchInput
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: root.query
                                    onTextChanged: {
                                        root.query = text;
                                        root.selectedIndex = 0;
                                    }
                                    color: "#e7e2d7"
                                    selectionColor: "#21252d"
                                    selectedTextColor: "#e7e2d7"
                                    font.family: "IBM Plex Sans"
                                    font.weight: Font.Normal
                                    font.pixelSize: 19
                                    cursorDelegate: Rectangle {
                                        width: 1.5
                                        color: "#86b5a8"
                                        visible: searchInput.activeFocus
                                    }

                                    Keys.onEscapePressed: root.closeRequested()
                                    Keys.onUpPressed: {
                                        if (root.results.length > 0) {
                                            root.selectedIndex = (root.selectedIndex - 1 + root.results.length) % root.results.length;
                                        }
                                    }
                                    Keys.onDownPressed: {
                                        if (root.results.length > 0) {
                                            root.selectedIndex = (root.selectedIndex + 1) % root.results.length;
                                        }
                                    }
                                    Keys.onReturnPressed: root.activateSelected()
                                    Keys.onEnterPressed: root.activateSelected()
                                }
                            }

                            Rectangle {
                                Layout.alignment: Qt.AlignVCenter
                                implicitWidth: escText.implicitWidth + 14
                                implicitHeight: escText.implicitHeight + 8
                                radius: 5
                                color: "transparent"
                                border.width: 1
                                border.color: Qt.rgba(1, 1, 1, 0.09)

                                Text {
                                    id: escText
                                    anchors.centerIn: parent
                                    text: "esc"
                                    color: "#858076"
                                    font.family: "IBM Plex Mono"
                                    font.weight: Font.Medium
                                    font.pixelSize: 11
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.closeRequested()
                                }
                            }
                        }

                        Rectangle {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            height: 1
                            color: Qt.rgba(1, 1, 1, 0.06)
                        }
                    }

                    // List area: padding 10px 8px, gap 2
                    Column {
                        id: listCol
                        width: parent.width - 16
                        x: 8
                        topPadding: 10
                        bottomPadding: 10
                        spacing: 2

                        Text {
                            text: root.sectionLabel
                            color: "#5a5750"
                            font.family: "IBM Plex Mono"
                            font.weight: Font.Medium
                            font.pointSize: 7.875
                            font.letterSpacing: 1.47
                            leftPadding: 14
                            rightPadding: 14
                            topPadding: 6
                            bottomPadding: 8
                        }

                        Repeater {
                            model: root.results

                            delegate: Rectangle {
                                id: rowRect
                                required property var modelData
                                required property int index
                                readonly property bool isSelected: index === root.selectedIndex

                                width: listCol.width
                                height: 54
                                radius: 9
                                color: isSelected
                                    ? Qt.rgba(1, 1, 1, 0.06)
                                    : (rowMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.045) : "transparent")

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 14
                                    anchors.rightMargin: 14
                                    spacing: 14

                                    // 34x34 monogram tile
                                    Rectangle {
                                        width: 34
                                        height: 34
                                        radius: 9
                                        border.width: 1
                                        border.color: Qt.rgba(1, 1, 1, 0.1)
                                        gradient: Gradient {
                                            GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.07) }
                                            GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.01) }
                                        }

                                        Text {
                                            anchors.centerIn: parent
                                            anchors.verticalCenterOffset: -1
                                            text: rowRect.modelData.initial
                                            color: rowRect.isSelected ? "#86b5a8" : "#b9b3a7"
                                            font.family: "Newsreader"
                                            font.italic: true
                                            font.weight: Font.Normal
                                            font.pixelSize: 19
                                            font.variableAxes: ({ "opsz": 19 })
                                        }
                                    }

                                    Column {
                                        Layout.fillWidth: true
                                        Layout.alignment: Qt.AlignVCenter
                                        spacing: 3

                                        Text {
                                            text: rowRect.modelData.nameHtml
                                            textFormat: Text.RichText
                                            color: "#e7e2d7"
                                            font.family: "IBM Plex Sans"
                                            font.weight: Font.Medium
                                            font.pixelSize: 15
                                            elide: Text.ElideRight
                                            width: parent.width
                                        }

                                        Text {
                                            text: rowRect.modelData.desc
                                            color: "#858076"
                                            font.family: "IBM Plex Sans"
                                            font.weight: Font.Normal
                                            font.pointSize: 9.375
                                            elide: Text.ElideRight
                                            width: parent.width
                                        }
                                    }

                                    Text {
                                        Layout.alignment: Qt.AlignVCenter
                                        text: rowRect.isSelected ? "↵" : (rowRect.modelData.key || "")
                                        color: "#858076"
                                        font.family: "IBM Plex Mono"
                                        font.weight: Font.Medium
                                        font.pixelSize: 11
                                    }
                                }

                                MouseArea {
                                    id: rowMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onEntered: root.selectedIndex = rowRect.index
                                    onClicked: root.activateItem(rowRect.modelData)
                                }
                            }
                        }

                        // No match message
                        Text {
                            visible: root.results.length === 0 && root.trimmedQuery.length > 0 && !root.isCalcMode
                            width: listCol.width
                            padding: 14
                            textFormat: Text.RichText
                            text: "<span style='color:#858076'>No applications match. </span><span style='color:#b9b3a7'>↵</span><span style='color:#858076'> runs </span><span style='color:#86b5a8'>" + root.escapeHtml(root.trimmedQuery) + "</span><span style='color:#858076'> in fish.</span>"
                            font.family: "IBM Plex Mono"
                            font.weight: Font.Normal
                            font.pixelSize: 13
                            wrapMode: Text.Wrap
                        }
                    }

                    // Footer: padding 12px 22px, gap 20, border-top 1px white@6%
                    Item {
                        width: parent.width
                        height: 36

                        Rectangle {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            height: 1
                            color: Qt.rgba(1, 1, 1, 0.06)
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 22
                            anchors.rightMargin: 22
                            spacing: 20

                            Text {
                                textFormat: Text.RichText
                                text: "<span style='color:#b9b3a7'>↑↓</span> <span style='color:#5a5750'>select</span>"
                                font.family: "IBM Plex Mono"
                                font.pointSize: 8.625
                                Layout.alignment: Qt.AlignVCenter
                            }
                            Text {
                                textFormat: Text.RichText
                                text: "<span style='color:#b9b3a7'>↵</span> <span style='color:#5a5750'>open</span>"
                                font.family: "IBM Plex Mono"
                                font.pointSize: 8.625
                                Layout.alignment: Qt.AlignVCenter
                            }
                            Text {
                                textFormat: Text.RichText
                                text: "<span style='color:#b9b3a7'>&gt;</span> <span style='color:#5a5750'>run in fish</span>"
                                font.family: "IBM Plex Mono"
                                font.pointSize: 8.625
                                Layout.alignment: Qt.AlignVCenter
                            }
                            Text {
                                textFormat: Text.RichText
                                text: "<span style='color:#b9b3a7'>=</span> <span style='color:#5a5750'>calculate</span>"
                                font.family: "IBM Plex Mono"
                                font.pointSize: 8.625
                                Layout.alignment: Qt.AlignVCenter
                            }
                            Item { Layout.fillWidth: true }
                            Text {
                                text: root.launcherShortcutLabel
                                color: "#5a5750"
                                font.family: "IBM Plex Mono"
                                font.pointSize: 8.625
                                Layout.alignment: Qt.AlignVCenter
                            }
                        }
                    }
                }
            }
        }
    }
}
