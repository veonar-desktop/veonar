import QtQuick
import QtQuick.Layouts
import "../../"

// A title, perhaps a note, and what belongs to it.
ColumnLayout {
    property string title
    property string note
    Layout.fillWidth: true
    spacing: 8

    Label {
        text: parent.title
        color: Theme.green
        font.pixelSize: Theme.fontSize + 3
        font.bold: true
    }
    Label {
        Layout.fillWidth: true
        visible: text !== ""
        text: parent.note
        color: Theme.fgDim
        font.pixelSize: Theme.fontSize
        wrapMode: Text.Wrap
    }
}
