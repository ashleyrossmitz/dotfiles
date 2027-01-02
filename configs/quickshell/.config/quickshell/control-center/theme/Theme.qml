pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    property string fontFamily: "Inter"

    // BEGIN theme-style
    property int radius: 12
    property int radiusSmall: 7
    property int windowRadius: 18
    property int borderWidth: 1
    property int cardBorderWidth: 1
    property int controlBorderWidth: 1
    property bool shadowEnabled: true
    property real shadowBlur: 32.0
    property real shadowOpacity: 0.4
    property real shadowOffset: 8.0
    property bool blurEnabled: true
    property real surfaceOpacity: 0.66
    property real windowOpacity: 0.72
    property real terminalOpacity: 0.82
    property real overlayOpacity: 0.32
    property real accentSoftOpacity: 0.2
    property real selectionTint: 0.45
    property bool fuzzelTransparent: true
    property real hoverOpacity: 0.07
    property real highlightOpacity: 0.08
    property string barStyle: "unified"
    property int barRadius: 12
    property real barOpacity: 0.62
    property int barPadding: 8
    property int barMargin: 16
    property int moduleSpacing: 8
    property bool moduleBackground: false
    property int pagePadding: 32
    property int cardPadding: 20
    property int rowHeight: 48
    property int sectionSpacing: 20
    property int sidebarWidth: 280
    property int animationDuration: 180
    property int windowAnimationDuration: 260
    property int titleSize: 30
    property int fontSizeDelta: 2
    property bool pillControls: true
    property bool monochromeIcons: true
    property int notificationPadding: 14
    property int notificationMargin: 10
    property int notificationOuterMargin: 6
    property real notificationOpacity: 0.6
    property int notificationWidth: 360
    property int notificationHeight: 180
    property int notificationIconSize: 40
    property int notificationIconRadius: 8
    property string notificationBodyStyle: "smaller"
    property string notificationLowBorderRole: "border"
    property real notificationCriticalOpacity: 0.86
    property int calendarPadding: 12
    property int calendarGap: 8
    property string controlCenterStyle: "refined"
    property string brandName: "Mac"
    property string brandMark: "M"
    property string windowTitle: "Mac Control Center"
    // END theme-style

    readonly property bool refined: controlCenterStyle === "refined"

    property color bg: "#1c1c1e"
    property color bgAlt: "#242426"
    property color bgCard: "#2c2c2e"
    property color bgRaised: "#3a3a3c"
    property color fg: "#ffffff"
    property color fgMuted: "#a4a4ab"
    property color fgSubtle: "#8e8e93"
    property color accent: "#0a84ff"
    property color accentDim: "#0e6ac7"
    property color border: "#48484a"
    property color warning: "#ffd60a"
    property color error: "#ff453a"

    readonly property color accentSoft: Qt.rgba(accent.r, accent.g, accent.b, accentSoftOpacity)
    readonly property color accentText: pillControls ? fg : bg
    readonly property color hover: Qt.rgba(1, 1, 1, hoverOpacity)
    readonly property color highlight: Qt.rgba(1, 1, 1, highlightOpacity)
    readonly property color overlay: Qt.rgba(0, 0, 0, overlayOpacity)
    readonly property color shadowColor: Qt.rgba(0, 0, 0, shadowOpacity)
    readonly property color windowSurface: Qt.rgba(bg.r, bg.g, bg.b, windowOpacity)
    readonly property color cardSurface: Qt.rgba(bgCard.r, bgCard.g, bgCard.b, surfaceOpacity)
    readonly property color altSurface: Qt.rgba(bgAlt.r, bgAlt.g, bgAlt.b, surfaceOpacity)
    readonly property color raisedSurface: Qt.rgba(bgRaised.r, bgRaised.g, bgRaised.b, surfaceOpacity)
    readonly property color insetSurface: Qt.rgba(bg.r, bg.g, bg.b, Math.min(1, surfaceOpacity + 0.08))

    function fontSize(base) {
        return Math.round(Number(base)) + fontSizeDelta;
    }
}
