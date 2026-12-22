import QtQuick
import "../../"

// A row of values, one of them chosen: choices = [[value, "text"], …].
Row {
    id: choice
    property var choices: []
    property var value
    signal chosen(var value)
    spacing: 4

    Repeater {
        model: choice.choices

        Rectangle {
            id: option
            required property var modelData
            readonly property bool active: modelData[0] === choice.value
            implicitWidth: optionText.implicitWidth + 18
            implicitHeight: 26
            radius: Theme.pillRadius
            activeFocusOnTab: true
            color: active ? Theme.green : optionHover.hovered ? Theme.bg3 : Theme.bg2
            border.width: activeFocus ? 2 : 0
            border.color: Theme.fgBright
            Keys.onSpacePressed: choice.chosen(modelData[0])

            Label {
                id: optionText
                anchors.centerIn: parent
                text: option.modelData[1]
                color: option.active ? Theme.bg0 : Theme.fg
                font.pixelSize: Theme.fontSize
            }
            HoverHandler { id: optionHover; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: choice.chosen(option.modelData[0]) }
        }
    }
}
