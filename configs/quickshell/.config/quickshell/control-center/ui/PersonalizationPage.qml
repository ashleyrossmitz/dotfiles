import QtQuick
import QtQuick.Layouts
import "../theme"
import "../services"

Item {
    id: root

    readonly property bool busy: PersonalizationService.applying
    readonly property bool ready: PersonalizationService.ready

    readonly property var cursorSizeOptions: {
        const sizes = PersonalizationService.cursorSizes.slice();
        if (PersonalizationService.currentCursorSize > 0
                && sizes.indexOf(PersonalizationService.currentCursorSize) === -1) {
            sizes.push(PersonalizationService.currentCursorSize);
        }
        sizes.sort(function(a, b) { return a - b; });
        return sizes;
    }

    function fileUrl(path) {
        return "file://" + encodeURI(String(path))
            .replace(/#/g, "%23")
            .replace(/\?/g, "%3F");
    }

    function fitLabel(value) {
        for (const fit of PersonalizationService.fits) {
            if (fit.value === value)
                return fit.label;
        }
        return value;
    }

    function paletteSwatches(colors) {
        const source = colors || ({});
        const tokens = [
            ["bg", "bg"],
            ["bg alt", "bg-alt"],
            ["card", "bg-card"],
            ["fg", "fg"],
            ["muted", "fg-muted"],
            ["accent", "accent"],
            ["border", "border"]
        ];
        return tokens.map(function(entry) {
            return {
                label: entry[0],
                value: source[entry[1]] || Theme.bg
            };
        });
    }

    Component.onCompleted: {
        if (!PersonalizationService.ready)
            PersonalizationService.refresh();
    }

    Flickable {
        id: scroll

        anchors.fill: parent
        clip: true
        contentWidth: width
        contentHeight: content.implicitHeight + Theme.pagePadding * 2
        boundsBehavior: Flickable.StopAtBounds

        ColumnLayout {
            id: content

            x: Theme.pagePadding
            y: Theme.pagePadding
            width: scroll.width - Theme.pagePadding * 2
            spacing: Theme.sectionSpacing

            PageHeader {
                title: "Personalization"
                subtitle: "Themes, color palettes, fonts, wallpapers and cursors"
            }

            RowLayout {
                visible: PersonalizationService.lastError !== ""
                Layout.fillWidth: true
                spacing: 12

                Text {
                    text: PersonalizationService.lastError
                    color: Theme.error
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize(11)
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                }

                TextButton {
                    text: "Reload"
                    visible: !root.busy
                    Layout.alignment: Qt.AlignTop
                    onClicked: PersonalizationService.refresh()
                }
            }

            Text {
                visible: PersonalizationService.statusText !== ""
                text: "• " + PersonalizationService.statusText
                color: Theme.accent
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize(11)
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
            }

            Text {
                visible: root.busy
                text: "Applying changes…"
                color: Theme.fgMuted
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize(11)
                Layout.fillWidth: true
            }

            Text {
                visible: !root.ready && PersonalizationService.loading
                text: "Loading personalization settings…"
                color: Theme.fgSubtle
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize(12)
                Layout.fillWidth: true
                Layout.preferredHeight: Theme.rowHeight
                verticalAlignment: Text.AlignVCenter
            }

            Text {
                visible: !root.ready && !PersonalizationService.loading
                    && PersonalizationService.lastError === ""
                text: "No personalization settings available."
                color: Theme.fgSubtle
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize(12)
                Layout.fillWidth: true
                Layout.preferredHeight: Theme.rowHeight
                verticalAlignment: Text.AlignVCenter
            }

            SettingsCard {
                visible: root.ready
                title: "Theme"
                description: "Complete looks for AshOS. A theme applies its palette, font, wallpaper and cursor together."

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 8
                    spacing: 10

                    Flow {
                        id: themeFlow

                        Layout.fillWidth: true
                        Layout.preferredHeight: implicitHeight
                        spacing: 12

                        Repeater {
                            model: PersonalizationService.themes

                            delegate: Rectangle {
                                id: themeCard

                                required property var modelData

                                readonly property bool active: modelData.active === true

                                width: 372
                                height: 218 + Theme.fontSizeDelta * 8
                                radius: Theme.radiusSmall
                                color: themeMouse.containsMouse ? Theme.raisedSurface : Theme.insetSurface
                                border.width: Theme.cardBorderWidth
                                border.color: themeCard.active ? Theme.accent
                                    : themeMouse.containsMouse ? Theme.fgSubtle : Theme.border

                                Behavior on color {
                                    ColorAnimation { duration: Theme.animationDuration }
                                }

                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: Theme.pillControls ? 12 : 10
                                    spacing: 6

                                    ThemePreview {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: 124
                                        colors: themeCard.modelData.colors || ({})
                                        style: themeCard.modelData.style || ({})
                                        fontFamily: themeCard.modelData.font || ""
                                        active: themeCard.active
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 8

                                        Text {
                                            text: themeCard.modelData.name || ""
                                            color: themeCard.active ? Theme.accent : Theme.fg
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontSize(13)
                                            font.weight: Font.DemiBold
                                            Layout.fillWidth: true
                                            elide: Text.ElideRight
                                        }

                                        Text {
                                            visible: themeCard.active
                                            text: "ACTIVE"
                                            color: Theme.accent
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontSize(8)
                                            font.letterSpacing: 1
                                        }
                                    }

                                    Text {
                                        text: themeCard.modelData.description || ""
                                        color: Theme.fgMuted
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSize(10)
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: 28 + Theme.fontSizeDelta * 2
                                        wrapMode: Text.WordWrap
                                        maximumLineCount: 2
                                        elide: Text.ElideRight
                                        verticalAlignment: Text.AlignTop
                                    }

                                    Text {
                                        text: (themeCard.modelData.font || "—")
                                            + " · " + (themeCard.modelData.cursorSize || 24)
                                            + " px cursor"
                                        color: Theme.fgSubtle
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSize(9)
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                    }
                                }

                                MouseArea {
                                    id: themeMouse

                                    anchors.fill: parent
                                    hoverEnabled: true
                                    enabled: !root.busy
                                    cursorShape: root.busy
                                        ? Qt.ArrowCursor : Qt.PointingHandCursor
                                    onClicked: PersonalizationService.applyTheme(
                                        themeCard.modelData.value)
                                }
                            }
                        }
                    }

                    Text {
                        visible: PersonalizationService.themes.length === 0
                        text: "No themes found. Add one under ~/.config/ash/themes/<name>/theme.toml."
                        color: Theme.fgSubtle
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize(11)
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                    }
                }
            }

            SettingsCard {
                visible: root.ready
                title: "Color palette"
                description: "The palette is shared by the terminal, bar, panels, notifications, lock screen and editor."

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 8
                    spacing: 10

                    Flow {
                        id: paletteFlow

                        Layout.fillWidth: true
                        Layout.preferredHeight: implicitHeight
                        spacing: 12

                        Repeater {
                            model: PersonalizationService.palettes

                            delegate: Rectangle {
                                id: paletteCard

                                required property var modelData

                                readonly property bool active: modelData.active === true

                                width: 372
                                height: 140
                                radius: Theme.radiusSmall
                                color: paletteMouse.containsMouse ? Theme.raisedSurface : Theme.insetSurface
                                border.width: Theme.cardBorderWidth
                                border.color: paletteCard.active ? Theme.accent
                                    : paletteMouse.containsMouse ? Theme.fgSubtle : Theme.border

                                Behavior on color {
                                    ColorAnimation { duration: Theme.animationDuration }
                                }

                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: Theme.pillControls ? 12 : 10
                                    spacing: 6

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 8

                                        Text {
                                            text: paletteCard.modelData.name || ""
                                            color: paletteCard.active ? Theme.accent : Theme.fg
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontSize(13)
                                            font.weight: Font.DemiBold
                                            Layout.fillWidth: true
                                            elide: Text.ElideRight
                                        }

                                        Text {
                                            visible: paletteCard.active
                                            text: "ACTIVE"
                                            color: Theme.accent
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontSize(8)
                                            font.letterSpacing: 1
                                        }
                                    }

                                    Text {
                                        text: paletteCard.modelData.description || ""
                                        color: Theme.fgMuted
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSize(10)
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: 26 + Theme.fontSizeDelta * 2
                                        wrapMode: Text.WordWrap
                                        maximumLineCount: 2
                                        elide: Text.ElideRight
                                        verticalAlignment: Text.AlignTop
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 6

                                        Repeater {
                                            model: root.paletteSwatches(
                                                paletteCard.modelData.colors)

                                            delegate: ColumnLayout {
                                                required property var modelData

                                                Layout.preferredWidth: 42
                                                spacing: 2

                                                Text {
                                                    text: modelData.label
                                                    color: Theme.fgSubtle
                                                    font.family: Theme.fontFamily
                                                    font.pixelSize: Theme.fontSize(8)
                                                    elide: Text.ElideRight
                                                    Layout.fillWidth: true
                                                }

                                                Rectangle {
                                                    Layout.preferredWidth: 42
                                                    Layout.preferredHeight: 22
                                                    radius: Theme.pillControls ? 4 : 0
                                                    color: modelData.value
                                                    border.width: Theme.cardBorderWidth
                                                    border.color: Theme.border
                                                }

                                                Text {
                                                    text: modelData.value
                                                    color: Theme.fgMuted
                                                    font.family: Theme.fontFamily
                                                    font.pixelSize: Theme.fontSize(8)
                                                    Layout.fillWidth: true
                                                    elide: Text.ElideRight
                                                }
                                            }
                                        }

                                        Item { Layout.fillWidth: true }
                                    }
                                }

                                MouseArea {
                                    id: paletteMouse

                                    anchors.fill: parent
                                    hoverEnabled: true
                                    enabled: !root.busy
                                    cursorShape: root.busy
                                        ? Qt.ArrowCursor : Qt.PointingHandCursor
                                    onClicked: PersonalizationService.applyPalette(
                                        paletteCard.modelData.value)
                                }
                            }
                        }
                    }

                    Text {
                        visible: PersonalizationService.palettes.length === 0
                        text: "No palettes found. Add presets under palettes/ or ~/.config/ash/palettes/."
                        color: Theme.fgSubtle
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize(11)
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                    }

                    Text {
                        text: "Palette changes rewrite every application config, the VSCodium theme and this Control Center. New terminal windows pick up the colors immediately."
                        color: Theme.fgSubtle
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize(10)
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                    }
                }
            }

            SettingsCard {
                visible: root.ready
                title: "Font"
                description: "One font family for the Control Center, terminal, bar, launcher, notifications and editor."

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 8
                    spacing: 10

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: Theme.rowHeight + 18
                        radius: Theme.radiusSmall
                        color: Theme.insetSurface
                        border.width: Theme.cardBorderWidth
                        border.color: Theme.border

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 3

                            Text {
                                text: root.ready ? PersonalizationService.currentFont : ""
                                color: Theme.fg
                                font.family: PersonalizationService.currentFont !== ""
                                    ? PersonalizationService.currentFont : Theme.fontFamily
                                font.pixelSize: Theme.fontSize(14)
                                font.weight: Font.DemiBold
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                            }

                            Text {
                                text: "The quick brown fox · 0123456789 · {} [] ()"
                                color: Theme.fgMuted
                                font.family: PersonalizationService.currentFont !== ""
                                    ? PersonalizationService.currentFont : Theme.fontFamily
                                font.pixelSize: Theme.fontSize(11)
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                            }
                        }
                    }

                    ChoiceList {
                        options: PersonalizationService.fonts
                        currentValue: PersonalizationService.currentFont
                        enabled: !root.busy
                        onSelected: function(value) {
                            PersonalizationService.applyFont(value);
                        }
                    }

                    Text {
                        visible: PersonalizationService.fonts.length === 0
                        text: "No fonts found."
                        color: Theme.fgSubtle
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize(11)
                        Layout.fillWidth: true
                    }

                    Text {
                        text: "Monospace families installed on the system and the bundled Inter family. Fontconfig uses the selected family as the global default. Waybar and notifications refresh automatically; restart other open applications to refresh their interface."
                        color: Theme.fgSubtle
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize(10)
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                    }
                }
            }

            SettingsCard {
                visible: root.ready
                title: "Wallpaper"
                description: "Built-in wallpapers ship with AshOS. Import your own images to add them to the list."

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 8
                    spacing: 12

                    Flow {
                        id: wallpaperFlow

                        Layout.fillWidth: true
                        Layout.preferredHeight: implicitHeight
                        spacing: 12

                        Repeater {
                            model: PersonalizationService.wallpapers

                            delegate: Rectangle {
                                id: wallpaperCard

                                required property var modelData

                                readonly property bool active: modelData.value
                                    === PersonalizationService.currentWallpaper

                                width: 250
                                height: 186
                                radius: Theme.radiusSmall
                                color: Theme.insetSurface
                                border.width: Theme.cardBorderWidth
                                border.color: wallpaperCard.active ? Theme.accent
                                    : wallpaperMouse.containsMouse ? Theme.fgSubtle : Theme.border
                                clip: true

                                Behavior on color {
                                    ColorAnimation { duration: Theme.animationDuration }
                                }

                                Rectangle {
                                    id: wallpaperPreview

                                    anchors.top: parent.top
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    height: 140
                                    color: Theme.altSurface
                                    clip: true

                                    Image {
                                        anchors.fill: parent
                                        source: root.fileUrl(wallpaperCard.modelData.path)
                                        sourceSize.width: 500
                                        sourceSize.height: 280
                                        fillMode: Image.PreserveAspectCrop
                                        asynchronous: true
                                        cache: true
                                    }

                                    Rectangle {
                                        visible: wallpaperCard.active
                                        anchors.top: parent.top
                                        anchors.right: parent.right
                                        anchors.topMargin: Theme.pillControls ? 10 : 8
                                        anchors.rightMargin: Theme.pillControls ? 10 : 8
                                        width: activeLabel.implicitWidth + 12
                                        height: 18
                                        radius: Theme.pillControls ? height / 2 : 0
                                        color: Theme.accent

                                        Text {
                                            id: activeLabel

                                            anchors.centerIn: parent
                                            text: "ACTIVE"
                                            color: Theme.accentText
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontSize(8)
                                            font.weight: Font.DemiBold
                                            font.letterSpacing: 0.8
                                        }
                                    }
                                }

                                ColumnLayout {
                                    anchors.top: wallpaperPreview.bottom
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.margins: 8
                                    spacing: 1

                                    Text {
                                        text: wallpaperCard.modelData.name || ""
                                        color: wallpaperCard.active
                                            ? Theme.accent : Theme.fg
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSize(11)
                                        font.weight: Font.DemiBold
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        text: (wallpaperCard.modelData.builtin
                                            ? "Built-in" : "Imported")
                                            + " · " + wallpaperCard.modelData.value
                                        color: Theme.fgSubtle
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSize(9)
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                    }
                                }

                                MouseArea {
                                    id: wallpaperMouse

                                    anchors.fill: parent
                                    hoverEnabled: true
                                    enabled: !root.busy
                                    cursorShape: root.busy
                                        ? Qt.ArrowCursor : Qt.PointingHandCursor
                                    onClicked: PersonalizationService.applyWallpaper(
                                        wallpaperCard.modelData.value)
                                }
                            }
                        }
                    }

                    Text {
                        visible: PersonalizationService.wallpapers.length === 0
                        text: "No wallpapers found."
                        color: Theme.fgSubtle
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize(11)
                        Layout.fillWidth: true
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 12

                        PushButton {
                            text: "Import wallpaper…"
                            enabled: !root.busy
                            onClicked: picker.open()
                        }

                        Text {
                            text: "PNG, JPEG, WebP, BMP or GIF. Imported files are copied to "
                                + PersonalizationService.customWallpaperDir
                            color: Theme.fgSubtle
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize(10)
                            Layout.fillWidth: true
                            elide: Text.ElideMiddle
                            wrapMode: Text.NoWrap
                        }
                    }

                    Divider {}

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Text {
                            text: "Fit mode"
                            color: Theme.fgMuted
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize(12)
                            Layout.preferredWidth: 120
                        }

                        Repeater {
                            model: PersonalizationService.fits

                            delegate: PushButton {
                                required property var modelData

                                text: modelData.label
                                primary: PersonalizationService.currentFit
                                    === modelData.value
                                enabled: !root.busy
                                onClicked: PersonalizationService.applyFit(
                                    modelData.value)
                            }
                        }

                        Item { Layout.fillWidth: true }
                    }

                    Text {
                        text: "Fill crops the image to cover the screen, Fit shows the whole image, Stretch fills the screen, Center keeps the native size and Tile repeats the image."
                        color: Theme.fgSubtle
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize(10)
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                    }
                }
            }

            SettingsCard {
                visible: root.ready
                title: "Cursor"
                description: "Pointer theme and size for niri and GTK applications."

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 8
                    spacing: 12

                    Flow {
                        id: cursorFlow

                        Layout.fillWidth: true
                        Layout.preferredHeight: implicitHeight
                        spacing: 12

                        Repeater {
                            model: PersonalizationService.cursors

                            delegate: Rectangle {
                                id: cursorCard

                                required property var modelData

                                readonly property bool active: modelData.value
                                    === PersonalizationService.currentCursor

                                width: 250
                                height: 166
                                radius: Theme.radiusSmall
                                color: cursorMouse.containsMouse ? Theme.raisedSurface : Theme.insetSurface
                                border.width: Theme.cardBorderWidth
                                border.color: cursorCard.active ? Theme.accent
                                    : cursorMouse.containsMouse ? Theme.fgSubtle : Theme.border

                                Behavior on color {
                                    ColorAnimation { duration: Theme.animationDuration }
                                }

                                Rectangle {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    anchors.top: parent.top
                                    anchors.topMargin: 12
                                    width: 98
                                    height: 98
                                    radius: Theme.radiusSmall
                                    color: Theme.altSurface
                                    border.width: Theme.cardBorderWidth
                                    border.color: Theme.border
                                    clip: true

                                    Image {
                                        anchors.fill: parent
                                        anchors.margins: 1
                                        source: cursorCard.modelData.preview !== ""
                                            ? root.fileUrl(cursorCard.modelData.preview) : ""
                                        sourceSize.width: 96
                                        sourceSize.height: 96
                                        smooth: false
                                        asynchronous: true
                                        cache: false
                                    }

                                    Text {
                                        anchors.centerIn: parent
                                        visible: cursorCard.modelData.preview === ""
                                        text: "No preview"
                                        color: Theme.fgSubtle
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSize(9)
                                    }
                                }

                                RowLayout {
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.bottom: parent.bottom
                                    anchors.leftMargin: 12
                                    anchors.rightMargin: 12
                                    anchors.bottomMargin: 10
                                    spacing: 8

                                    Text {
                                        text: cursorCard.modelData.name || ""
                                        color: cursorCard.active
                                            ? Theme.accent : Theme.fg
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSize(12)
                                        font.weight: Font.DemiBold
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        visible: cursorCard.active
                                        text: "ACTIVE"
                                        color: Theme.accent
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSize(8)
                                        font.letterSpacing: 1
                                    }
                                }

                                MouseArea {
                                    id: cursorMouse

                                    anchors.fill: parent
                                    hoverEnabled: true
                                    enabled: !root.busy
                                    cursorShape: root.busy
                                        ? Qt.ArrowCursor : Qt.PointingHandCursor
                                    onClicked: PersonalizationService.applyCursor(
                                        cursorCard.modelData.value)
                                }
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Text {
                            text: "Cursor size"
                            color: Theme.fgMuted
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize(12)
                            Layout.preferredWidth: 120
                        }

                        Repeater {
                            model: root.cursorSizeOptions

                            delegate: PushButton {
                                required property var modelData

                                readonly property int size: Number(modelData)

                                text: size + " px"
                                primary: PersonalizationService.currentCursorSize
                                    === size
                                enabled: !root.busy
                                onClicked: PersonalizationService.setCursorSize(size)
                            }
                        }

                        Item { Layout.fillWidth: true }
                    }

                    Text {
                        text: "The cursor theme is included by niri and applied to GTK applications. Some applications may need a restart or the pointer to move over the window."
                        color: Theme.fgSubtle
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize(10)
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                    }
                }
            }

            SettingsCard {
                visible: root.ready
                title: "Reset"
                description: "Return to the original Ash look. Imported wallpapers and custom presets stay on disk."

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 8
                    spacing: 0

                    InfoRow {
                        label: "Active look"
                        value: PersonalizationService.currentThemeName
                    }
                    Divider {}
                    InfoRow {
                        label: "Palette"
                        value: PersonalizationService.currentPaletteName
                    }
                    Divider {}
                    InfoRow {
                        label: "Font"
                        value: PersonalizationService.currentFont
                    }
                    Divider {}
                    InfoRow {
                        label: "Wallpaper"
                        value: PersonalizationService.currentWallpaperName
                            + " · " + root.fitLabel(PersonalizationService.currentFit)
                    }
                    Divider {}
                    InfoRow {
                        label: "Cursor"
                        value: PersonalizationService.currentCursor
                            + " · " + PersonalizationService.currentCursorSize + " px"
                    }
                    Divider {}

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: 10
                        spacing: 12

                        Text {
                            text: "Restores the Ash palette, Departure Mono, the lain wallpaper, the Adwaita cursor, 24 px size and fill fit."
                            color: Theme.fgSubtle
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize(10)
                            Layout.fillWidth: true
                            wrapMode: Text.WordWrap
                        }

                        PushButton {
                            text: "Restore Ash defaults"
                            enabled: !root.busy
                            onClicked: PersonalizationService.reset()
                        }
                    }
                }
            }

            Text {
                visible: root.ready
                text: "Changes are written to the dotfiles repository and applied immediately. Open applications pick up new colors and fonts on reload or restart."
                color: Theme.fgSubtle
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize(10)
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
            }

            Item {
                Layout.fillHeight: true
                implicitHeight: 1
            }
        }
    }

    WallpaperPicker {
        id: picker

        onWallpaperChosen: function(path) {
            PersonalizationService.importWallpaper(path);
        }
    }
}
