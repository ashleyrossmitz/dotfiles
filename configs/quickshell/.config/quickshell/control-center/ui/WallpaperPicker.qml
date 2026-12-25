import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Qt.labs.folderlistmodel
import Quickshell
import "../theme"

Item {
    id: root

    property bool opened: false
    property string currentPath: ""
    property string selectedPath: ""

    readonly property string homePath: Quickshell.env("HOME")
    readonly property bool canGoUp: root.currentPath !== "" && root.currentPath !== "/"

    signal wallpaperChosen(string path)

    anchors.fill: parent
    visible: root.opened
    z: 100

    function open() {
        root.opened = true;
    }

    function close() {
        root.opened = false;
    }

    function startPath() {
        return root.homePath + "/Pictures";
    }

    function fileUrl(path) {
        return "file://" + encodeURI(String(path))
            .replace(/#/g, "%23")
            .replace(/\?/g, "%3F");
    }

    function pathOf(value) {
        let text = String(value);
        if (text.startsWith("file://"))
            text = decodeURIComponent(text.slice(7));
        return text;
    }

    function parentFolder(path) {
        const normalized = String(path).replace(/\/+$/, "");
        if (normalized === "")
            return "/";
        const index = normalized.lastIndexOf("/");
        return index <= 0 ? "/" : normalized.slice(0, index);
    }

    function openFolder(path) {
        root.selectedPath = "";
        root.currentPath = path;
        folderModel.folder = root.fileUrl(path);
        fileList.positionViewAtBeginning();
    }

    function activateEntry(path, isDirectory) {
        const target = root.pathOf(path);
        if (isDirectory)
            root.openFolder(target);
        else
            root.selectedPath = target;
    }

    function chooseSelected() {
        if (root.selectedPath === "")
            return;
        root.wallpaperChosen(root.selectedPath);
        root.close();
    }

    onOpenedChanged: {
        if (root.opened)
            root.openFolder(root.startPath());
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.overlay
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.close()
    }

    Item {
        id: panelWrap

        anchors.centerIn: parent
        width: Math.min(parent.width - 80, 720)
        height: Math.min(parent.height - 80, 520)

        RectangularShadow {
            anchors.fill: panel
            visible: Theme.shadowEnabled
            radius: panel.radius
            color: Theme.shadowColor
            blur: Theme.shadowBlur
            spread: 0
            offset.x: 0
            offset.y: Theme.shadowOffset
        }

        Rectangle {
            id: panel

            anchors.fill: parent
            radius: Theme.radius
            color: Theme.cardSurface
            border.width: Theme.cardBorderWidth
            border.color: Theme.border

            GlassHighlight {
                cornerRadius: panel.radius
                z: 2
            }

            MouseArea {
                anchors.fill: parent
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Theme.cardPadding
                spacing: Theme.pillControls ? 12 : 10

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12

                    Text {
                        text: "Import wallpaper"
                        color: Theme.fg
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize(16)
                        font.weight: Font.DemiBold
                        Layout.fillWidth: true
                    }

                    Text {
                        text: "PNG, JPEG, WebP, BMP or GIF"
                        color: Theme.fgSubtle
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize(10)
                    }

                    TextButton {
                        text: "Close"
                        onClicked: root.close()
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    PushButton {
                        text: "Up"
                        enabled: root.canGoUp
                        onClicked: root.openFolder(root.parentFolder(root.currentPath))
                    }

                    PushButton {
                        text: "Pictures"
                        onClicked: root.openFolder(root.homePath + "/Pictures")
                    }

                    PushButton {
                        text: "Wallpapers"
                        onClicked: root.openFolder(root.homePath + "/Pictures/Wallpapers")
                    }

                    PushButton {
                        text: "Home"
                        onClicked: root.openFolder(root.homePath)
                    }

                    Text {
                        text: root.currentPath
                        color: Theme.fgMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize(10)
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignRight
                        elide: Text.ElideMiddle
                        wrapMode: Text.NoWrap
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: Theme.radiusSmall
                    color: Theme.insetSurface
                    border.width: Theme.cardBorderWidth
                    border.color: Theme.border
                    clip: true

                    ListView {
                        id: fileList

                        anchors.fill: parent
                        anchors.margins: Theme.pillControls ? 8 : 6
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        spacing: 2
                        model: FolderListModel {
                            id: folderModel

                            showDirs: true
                            showFiles: true
                            showHidden: false
                            showDirsFirst: true
                            sortField: FolderListModel.Name
                            nameFilters: [
                                "*.png", "*.PNG",
                                "*.jpg", "*.JPG",
                                "*.jpeg", "*.JPEG",
                                "*.webp", "*.WEBP",
                                "*.bmp", "*.BMP",
                                "*.gif", "*.GIF"
                            ]
                        }

                        delegate: Rectangle {
                            id: entry

                            required property string fileName
                            required property string filePath
                            required property bool fileIsDir

                            readonly property bool selected: !entry.fileIsDir
                                && root.selectedPath === root.pathOf(entry.filePath)

                            width: ListView.view.width
                            height: Math.max(32, Theme.rowHeight - 12)
                            radius: Theme.radiusSmall
                            color: entryMouse.containsMouse ? Theme.hover
                                : entry.selected ? Theme.accentSoft : "transparent"

                            Behavior on color {
                                ColorAnimation { duration: Theme.animationDuration }
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 8
                                anchors.rightMargin: 8
                                spacing: 10

                                Text {
                                    text: entry.fileIsDir ? "DIR" : "IMG"
                                    color: entry.fileIsDir ? Theme.accent : Theme.fgSubtle
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSize(8)
                                    font.letterSpacing: 0.8
                                    Layout.preferredWidth: 26
                                }

                                Text {
                                    text: entry.fileName
                                    color: entry.selected ? Theme.accent : Theme.fg
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSize(12)
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                }

                                Text {
                                    visible: entry.fileIsDir
                                    text: "›"
                                    color: Theme.fgSubtle
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSize(14)
                                }
                            }

                            MouseArea {
                                id: entryMouse

                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.activateEntry(entry.filePath, entry.fileIsDir)
                                onDoubleClicked: {
                                    if (entry.fileIsDir)
                                        return;
                                    root.selectedPath = root.pathOf(entry.filePath);
                                    root.chooseSelected();
                                }
                            }
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: folderModel.count === 0
                        text: "No images in this folder"
                        color: Theme.fgSubtle
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize(11)
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12

                    Rectangle {
                        visible: root.selectedPath !== ""
                        Layout.preferredWidth: 96
                        Layout.preferredHeight: 54
                        radius: Theme.radiusSmall
                        color: Theme.altSurface
                        border.width: Theme.cardBorderWidth
                        border.color: Theme.border
                        clip: true

                        Image {
                            anchors.fill: parent
                            source: root.selectedPath !== ""
                                ? root.fileUrl(root.selectedPath) : ""
                            sourceSize.width: 192
                            sourceSize.height: 108
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            cache: false
                        }
                    }

                    Text {
                        text: root.selectedPath !== ""
                            ? root.selectedPath : "Select an image to import"
                        color: root.selectedPath !== "" ? Theme.fg : Theme.fgSubtle
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize(11)
                        Layout.fillWidth: true
                        elide: Text.ElideMiddle
                        wrapMode: Text.NoWrap
                    }

                    PushButton {
                        text: "Use wallpaper"
                        primary: root.selectedPath !== ""
                        enabled: root.selectedPath !== ""
                        onClicked: root.chooseSelected()
                    }
                }
            }
        }
    }
}
