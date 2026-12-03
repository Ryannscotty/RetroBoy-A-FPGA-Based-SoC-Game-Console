import QtQuick 2.15
import QtQuick.Controls 2.15

// A Button with a custom background: rounded corners come from the
// Rectangle's radius, and the border reacts to hover, focus and press.
Button {
    id: root
    width: 55
    height: 20
    padding: 0
    text: "SETTINGS"

    property int borderWidth: 2
    property int hoverBorderWidth: 4
    property int pressedBorderWidth: 5
    property color borderColor: "#64748b"
    property color hoverBorderColor: "#94a3b8"
    property color pressedBorderColor: "#4ade80"
    property color fillColor: "#e0e0e0"
    property color textColor: "black"

    contentItem: Text {
        text: root.text
        color: root.textColor
        font.family: "Helvetica"
        font.pixelSize: 10
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }

    // Keyboard focus gets the hover look, so the button still highlights
    // when it's selected with the keyboard instead of a mouse.
    background: Rectangle {
        radius: 4
        color: root.fillColor
        border.width: root.down ? root.pressedBorderWidth :
                      root.hovered || root.visualFocus ? root.hoverBorderWidth :
                      root.borderWidth
        border.color: root.down ? root.pressedBorderColor :
                      root.hovered || root.visualFocus ? root.hoverBorderColor :
                      root.borderColor
    }
}
