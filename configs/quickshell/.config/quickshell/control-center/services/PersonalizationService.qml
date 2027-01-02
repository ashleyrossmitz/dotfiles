pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "../theme"

Singleton {
    id: root

    readonly property string backend: Quickshell.env("HOME") + "/dotfiles/scripts/personalization"

    property bool loading: true
    property bool applying: false
    property bool refreshPending: false
    property string loadError: ""
    property string actionError: ""
    property string statusText: ""
    property string pendingStatus: ""
    property bool actionRewritesTheme: false
    property var data: ({})

    readonly property string lastError: root.actionError !== ""
        ? root.actionError : root.loadError
    readonly property bool ready: root.data !== undefined && root.data !== null
        && root.data.theme !== undefined

    readonly property var themes: root.data.themes || []
    readonly property var palettes: root.data.palettes || []
    readonly property var fonts: root.data.fonts || []
    readonly property var wallpapers: root.data.wallpapers || []
    readonly property var cursors: root.data.cursors || []
    readonly property var fits: root.data.fits || []
    readonly property var cursorSizes: root.data.cursorSizes || []
    readonly property var colors: root.data.colors || ({})
    readonly property var style: root.data.style || ({})

    readonly property string currentTheme: root.data.theme || ""
    readonly property string currentThemeName: root.data.themeName || "Custom"
    readonly property string currentPalette: root.data.palette || ""
    readonly property string currentPaletteName: root.data.paletteName || ""
    readonly property string currentFont: root.data.font || ""
    readonly property string currentWallpaper: root.data.wallpaper || ""
    readonly property string currentWallpaperName: root.data.wallpaperName || ""
    readonly property string currentWallpaperPath: root.data.wallpaperPath || ""
    readonly property string currentFit: root.data.wallpaperFit || "fill"
    readonly property string currentCursor: root.data.cursor || ""
    readonly property int currentCursorSize: Number(root.data.cursorSize || 24)
    readonly property string customWallpaperDir: root.data.customWallpaperDir || ""

    readonly property bool hasCustomWallpapers: {
        for (const wallpaper of root.wallpapers) {
            if (!wallpaper.builtin)
                return true;
        }
        return false;
    }

    Component.onCompleted: root.refresh()

    Timer {
        id: statusTimer

        interval: 3500
        onTriggered: root.statusText = ""
    }

    Process {
        id: stateProcess

        command: [root.backend, "state"]
        running: false

        stdout: StdioCollector {
            id: stateStdout
        }

        stderr: StdioCollector {
            id: stateStderr
        }

        onExited: function(exitCode) {
            root.loading = false;
            if (root.applying) {
                root.refreshPending = false;
                return;
            }
            if (exitCode !== 0) {
                root.loadError = root.cleanError(stateStderr.text)
                    || "Failed to load personalization settings";
                root.refreshPending = false;
                return;
            }

            let parsed;
            try {
                parsed = JSON.parse(stateStdout.text);
            } catch (error) {
                root.loadError = "Failed to parse personalization settings";
                root.refreshPending = false;
                return;
            }

            root.data = parsed;
            root.loadError = "";
            root.applyLiveTheme();

            if (root.refreshPending) {
                root.refreshPending = false;
                root.refresh();
            }
        }
    }

    Process {
        id: actionProcess

        command: []
        running: false

        stdout: StdioCollector {
            id: actionStdout
        }

        stderr: StdioCollector {
            id: actionStderr
        }

        onRunningChanged: {
            if (!running && root.applying) {
                root.applying = false;
                root.restoreFileWatcher();
                root.actionError = "Failed to start the personalization backend";
                root.pendingStatus = "";
            }
        }

        onExited: function(exitCode) {
            const reloadNeeded = root.actionRewritesTheme && exitCode === 0;
            root.applying = false;
            root.restoreFileWatcher();
            if (exitCode !== 0) {
                root.actionError = root.cleanError(actionStderr.text)
                    || "Failed to apply the setting";
                root.pendingStatus = "";
                return;
            }

            let parsed;
            try {
                parsed = JSON.parse(actionStdout.text);
            } catch (error) {
                root.actionError = "Failed to parse the updated personalization state";
                root.pendingStatus = "";
                if (reloadNeeded)
                    Qt.callLater(function() { Quickshell.reload(false); });
                return;
            }

            root.data = parsed;
            root.loading = false;
            root.loadError = "";
            root.actionError = "";
            root.applyLiveTheme();
            root.statusText = root.pendingStatus;
            root.pendingStatus = "";
            if (root.statusText !== "")
                statusTimer.restart();
            if (reloadNeeded)
                Qt.callLater(function() { Quickshell.reload(false); });
        }
    }

    function cleanError(text) {
        return String(text || "").trim().replace(/^error:\s*/i, "");
    }

    function refresh() {
        if (stateProcess.running) {
            root.refreshPending = true;
            return;
        }
        root.loading = !root.ready;
        stateProcess.running = true;
    }

    function applyLiveTheme() {
        const palette = root.colors;
        if (palette["bg"]) Theme.bg = palette["bg"];
        if (palette["bg-alt"]) Theme.bgAlt = palette["bg-alt"];
        if (palette["bg-card"]) Theme.bgCard = palette["bg-card"];
        if (palette["bg-raised"]) Theme.bgRaised = palette["bg-raised"];
        if (palette["fg"]) Theme.fg = palette["fg"];
        if (palette["fg-muted"]) Theme.fgMuted = palette["fg-muted"];
        if (palette["fg-subtle"]) Theme.fgSubtle = palette["fg-subtle"];
        if (palette["accent"]) Theme.accent = palette["accent"];
        if (palette["accent-dim"]) Theme.accentDim = palette["accent-dim"];
        if (palette["border"]) Theme.border = palette["border"];
        if (palette["warning"]) Theme.warning = palette["warning"];
        if (palette["error"]) Theme.error = palette["error"];
        if (root.currentFont !== "")
            Theme.fontFamily = root.currentFont;
        root.applyLiveStyle();
    }

    function applyLiveStyle() {
        const style = root.style;
        if (style.radius !== undefined) Theme.radius = style.radius;
        if (style.radiusSmall !== undefined) Theme.radiusSmall = style.radiusSmall;
        if (style.windowRadius !== undefined) Theme.windowRadius = style.windowRadius;
        if (style.borderWidth !== undefined) Theme.borderWidth = style.borderWidth;
        if (style.cardBorderWidth !== undefined) Theme.cardBorderWidth = style.cardBorderWidth;
        if (style.controlBorderWidth !== undefined) Theme.controlBorderWidth = style.controlBorderWidth;
        if (style.shadowEnabled !== undefined) Theme.shadowEnabled = style.shadowEnabled;
        if (style.shadowBlur !== undefined) Theme.shadowBlur = style.shadowBlur;
        if (style.shadowOpacity !== undefined) Theme.shadowOpacity = style.shadowOpacity;
        if (style.shadowOffset !== undefined) Theme.shadowOffset = style.shadowOffset;
        if (style.blurEnabled !== undefined) Theme.blurEnabled = style.blurEnabled;
        if (style.surfaceOpacity !== undefined) Theme.surfaceOpacity = style.surfaceOpacity;
        if (style.windowOpacity !== undefined) Theme.windowOpacity = style.windowOpacity;
        if (style.terminalOpacity !== undefined) Theme.terminalOpacity = style.terminalOpacity;
        if (style.overlayOpacity !== undefined) Theme.overlayOpacity = style.overlayOpacity;
        if (style.accentSoftOpacity !== undefined) Theme.accentSoftOpacity = style.accentSoftOpacity;
        if (style.selectionTint !== undefined) Theme.selectionTint = style.selectionTint;
        if (style.fuzzelTransparent !== undefined) Theme.fuzzelTransparent = style.fuzzelTransparent;
        if (style.hoverOpacity !== undefined) Theme.hoverOpacity = style.hoverOpacity;
        if (style.highlightOpacity !== undefined) Theme.highlightOpacity = style.highlightOpacity;
        if (style.barStyle !== undefined) Theme.barStyle = style.barStyle;
        if (style.barRadius !== undefined) Theme.barRadius = style.barRadius;
        if (style.barOpacity !== undefined) Theme.barOpacity = style.barOpacity;
        if (style.barPadding !== undefined) Theme.barPadding = style.barPadding;
        if (style.barMargin !== undefined) Theme.barMargin = style.barMargin;
        if (style.moduleSpacing !== undefined) Theme.moduleSpacing = style.moduleSpacing;
        if (style.moduleBackground !== undefined) Theme.moduleBackground = style.moduleBackground;
        if (style.pagePadding !== undefined) Theme.pagePadding = style.pagePadding;
        if (style.cardPadding !== undefined) Theme.cardPadding = style.cardPadding;
        if (style.rowHeight !== undefined) Theme.rowHeight = style.rowHeight;
        if (style.sectionSpacing !== undefined) Theme.sectionSpacing = style.sectionSpacing;
        if (style.sidebarWidth !== undefined) Theme.sidebarWidth = style.sidebarWidth;
        if (style.animationDuration !== undefined) Theme.animationDuration = style.animationDuration;
        if (style.windowAnimationDuration !== undefined) Theme.windowAnimationDuration = style.windowAnimationDuration;
        if (style.titleSize !== undefined) Theme.titleSize = style.titleSize;
        if (style.fontSizeDelta !== undefined) Theme.fontSizeDelta = style.fontSizeDelta;
        if (style.pillControls !== undefined) Theme.pillControls = style.pillControls;
        if (style.monochromeIcons !== undefined) Theme.monochromeIcons = style.monochromeIcons;
        if (style.notificationPadding !== undefined) Theme.notificationPadding = style.notificationPadding;
        if (style.notificationMargin !== undefined) Theme.notificationMargin = style.notificationMargin;
        if (style.notificationOuterMargin !== undefined) Theme.notificationOuterMargin = style.notificationOuterMargin;
        if (style.notificationOpacity !== undefined) Theme.notificationOpacity = style.notificationOpacity;
        if (style.notificationWidth !== undefined) Theme.notificationWidth = style.notificationWidth;
        if (style.notificationHeight !== undefined) Theme.notificationHeight = style.notificationHeight;
        if (style.notificationIconSize !== undefined) Theme.notificationIconSize = style.notificationIconSize;
        if (style.notificationIconRadius !== undefined) Theme.notificationIconRadius = style.notificationIconRadius;
        if (style.notificationBodyStyle !== undefined) Theme.notificationBodyStyle = style.notificationBodyStyle;
        if (style.notificationLowBorderRole !== undefined) Theme.notificationLowBorderRole = style.notificationLowBorderRole;
        if (style.notificationCriticalOpacity !== undefined) Theme.notificationCriticalOpacity = style.notificationCriticalOpacity;
        if (style.calendarPadding !== undefined) Theme.calendarPadding = style.calendarPadding;
        if (style.calendarGap !== undefined) Theme.calendarGap = style.calendarGap;
        if (style.controlCenterStyle !== undefined) Theme.controlCenterStyle = style.controlCenterStyle;
        if (style.brandName !== undefined) Theme.brandName = style.brandName;
        if (style.brandMark !== undefined) Theme.brandMark = style.brandMark;
        if (style.windowTitle !== undefined) Theme.windowTitle = style.windowTitle;
    }

    function restoreFileWatcher() {
        if (!root.actionRewritesTheme)
            return;
        root.actionRewritesTheme = false;
        Quickshell.watchFiles = true;
    }

    function runAction(args, status) {
        if (root.applying)
            return;
        root.actionError = "";
        root.statusText = "";
        root.pendingStatus = status || "";
        root.actionRewritesTheme = args.length > 0
            && ["theme", "palette", "font", "reset"].indexOf(String(args[0])) !== -1;
        if (root.actionRewritesTheme)
            Quickshell.watchFiles = false;
        root.applying = true;
        actionProcess.command = [root.backend].concat(args);
        actionProcess.running = true;
    }

    function applyTheme(theme) {
        root.runAction(["theme", String(theme)], "Theme applied");
    }

    function applyPalette(palette) {
        root.runAction(["palette", String(palette)], "Palette applied");
    }

    function applyFont(family) {
        root.runAction(["font", String(family)], "Font applied");
    }

    function applyWallpaper(name) {
        root.runAction(["wallpaper", String(name)], "Wallpaper applied");
    }

    function applyFit(fit) {
        root.runAction(["fit", String(fit)], "Wallpaper fit updated");
    }

    function applyCursor(name) {
        root.runAction(["cursor", String(name)], "Cursor applied");
    }

    function setCursorSize(size) {
        root.runAction(["cursor-size", String(size)], "Cursor size updated");
    }

    function importWallpaper(path) {
        root.runAction(["import-wallpaper", String(path)], "Wallpaper imported");
    }

    function reset() {
        root.runAction(["reset"], "Ash look restored");
    }

    function clearActionError() {
        root.actionError = "";
    }
}
