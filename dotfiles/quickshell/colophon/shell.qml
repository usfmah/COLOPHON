import QtQuick
import Quickshell
import Quickshell.Io

ShellRoot {
    id: shellRoot

    property string activeOverlay: "none"
    property int unreadCount: 0

    NiriService {
        id: niriService
    }

    StatsService {
        id: statsService
    }

    AppService {
        id: appService
    }

    SystemService {
        id: systemService
    }

    function focusedScreen() {
        const screens = Quickshell.screens;
        if (!screens || screens.length === 0) return null;
        for (let i = 0; i < niriService.workspaces.length; i++) {
            const ws = niriService.workspaces[i];
            if (ws.is_focused) {
                for (let j = 0; j < screens.length; j++) {
                    if (screens[j].name === ws.output) return screens[j];
                }
            }
        }
        return screens[0];
    }

    Variants {
        id: readoutVariants
        model: Quickshell.screens

        delegate: BackgroundReadout {
            required property var modelData
            screen: modelData
            sys: systemService
        }
    }

    Variants {
        id: barVariants
        model: Quickshell.screens

        delegate: TopBar {
            required property var modelData
            screen: modelData
            niri: niriService
            stats: statsService
            sys: systemService
            activeOverlay: shellRoot.activeOverlay
            unreadCount: notificationPopup.unreadCount
            onToggleLauncher: {
                shellRoot.activeOverlay = shellRoot.activeOverlay === "launcher" ? "none" : "launcher";
            }
            onToggleSettings: {
                shellRoot.activeOverlay = shellRoot.activeOverlay === "settings" ? "none" : "settings";
                if (shellRoot.activeOverlay === "settings") notificationPopup.clearUnread();
            }
        }
    }

    LauncherPanel {
        id: launcherPanel
        screen: shellRoot.focusedScreen()
        open: shellRoot.activeOverlay === "launcher"
        appService: appService
        onCloseRequested: shellRoot.activeOverlay = "none"
    }

    QuickSettingsPanel {
        id: quickSettingsPanel
        screen: shellRoot.focusedScreen()
        open: shellRoot.activeOverlay === "settings"
        sys: systemService
        stats: statsService
        onCloseRequested: shellRoot.activeOverlay = "none"
    }

    NotificationPopup {
        id: notificationPopup
        screen: shellRoot.focusedScreen()
        dndOn: systemService.dndOn
        suppressedByOverlay: shellRoot.activeOverlay === "settings"
    }

    IpcHandler {
        target: "colophon"

        function toggleLauncher(): string {
            shellRoot.activeOverlay = shellRoot.activeOverlay === "launcher" ? "none" : "launcher";
            return shellRoot.activeOverlay;
        }

        function setLauncherQuery(q: string): string {
            shellRoot.activeOverlay = "launcher";
            launcherPanel.query = q;
            return launcherPanel.query;
        }

        function toggleSettings(): string {
            shellRoot.activeOverlay = shellRoot.activeOverlay === "settings" ? "none" : "settings";
            return shellRoot.activeOverlay;
        }

        function closeAll(): string {
            shellRoot.activeOverlay = "none";
            return "none";
        }

        function inspectBar(): string {
            let out = [];
            for (let i = 0; i < barVariants.instances.length; i++) {
                out.push(barVariants.instances[i].inspectMetrics());
            }
            return JSON.stringify(out, null, 2);
        }

        function inspectLauncher(): string {
            return JSON.stringify(launcherPanel.inspectMetrics(), null, 2);
        }

        function inspectSettings(): string {
            return JSON.stringify(quickSettingsPanel.inspectMetrics(), null, 2);
        }

        function inspectNotify(): string {
            return JSON.stringify(notificationPopup.inspectMetrics(), null, 2);
        }
    }
}
