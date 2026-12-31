pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    property string fontFamily: "Departure Mono"

    // BEGIN theme-style
    property int radius: 0
    property int radiusSmall: 0
    property int windowRadius: 0
    property int borderWidth: 2
    property int cardBorderWidth: 1
    property int controlBorderWidth: 1
    property bool shadowEnabled: false
    property real shadowBlur: 0.0
    property real shadowOpacity: 0.0
    property real shadowOffset: 0.0
    property bool blurEnabled: false
    property real surfaceOpacity: 1.0
    property real windowOpacity: 1.0
    property real terminalOpacity: 0.85
    property real overlayOpacity: 0.55
    property real accentSoftOpacity: 0.14
    property real selectionTint: 0.0
    property bool fuzzelTransparent: false
    property real hoverOpacity: 0.045
    property real highlightOpacity: 0.0
    property string barStyle: "separated"
    property int barRadius: 0
    property real barOpacity: 1.0
    property int barPadding: 0
    property int barMargin: 0
    property int moduleSpacing: 8
    property bool moduleBackground: true
    property int pagePadding: 28
    property int cardPadding: 18
    property int rowHeight: 44
    property int sectionSpacing: 18
    property int sidebarWidth: 268
    property int animationDuration: 120
    property int windowAnimationDuration: 300
    property int titleSize: 28
    property int fontSizeDelta: 0
    property bool pillControls: false
    property bool monochromeIcons: false
    property int notificationPadding: 5
    property int notificationMargin: 10
    property int notificationOuterMargin: 0
    property real notificationOpacity: 1.0
    property int notificationWidth: 300
    property int notificationHeight: 100
    property int notificationIconSize: 64
    property int notificationIconRadius: 0
    property string notificationBodyStyle: "same"
    property string notificationLowBorderRole: "accent-dim"
    property real notificationCriticalOpacity: 1.0
    property int calendarPadding: 8
    property int calendarGap: 4
    // END theme-style

    property color bg: "#1c171d"
    property color bgAlt: "#2a1d33"
    property color bgCard: "#241a2b"
    property color bgRaised: "#2a2330"
    property color fg: "#e6dcb4"
    property color fgMuted: "#a3ad95"
    property color fgSubtle: "#8a7a8f"
    property color accent: "#d4857a"
    property color accentDim: "#8a5a6b"
    property color border: "#5c3d6b"
    property color warning: "#b79a6a"
    property color error: "#b5628f"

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
