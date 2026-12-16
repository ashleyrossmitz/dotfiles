pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    readonly property string fontFamily: "Departure Mono"
    // The Ash theme is square: every control uses sharp corners.
    readonly property int radius: 0
    readonly property int radiusSmall: 0
    readonly property int pagePadding: 28
    readonly property int cardPadding: 18
    readonly property int rowHeight: 44

    readonly property color bg: "#1c171d"
    readonly property color bgAlt: "#2a1d33"
    readonly property color bgCard: "#241a2b"
    readonly property color bgRaised: "#2a2330"
    readonly property color fg: "#e6dcb4"
    readonly property color fgMuted: "#a3ad95"
    readonly property color fgSubtle: "#8a7a8f"
    readonly property color accent: "#d4857a"
    readonly property color accentDim: "#8a5a6b"
    readonly property color border: "#5c3d6b"
    readonly property color warning: "#b79a6a"
    readonly property color error: "#b5628f"

    readonly property color accentSoft: Qt.rgba(accent.r, accent.g, accent.b, 0.14)
    readonly property color hover: Qt.rgba(1, 1, 1, 0.045)
    readonly property color overlay: Qt.rgba(0, 0, 0, 0.22)
}
