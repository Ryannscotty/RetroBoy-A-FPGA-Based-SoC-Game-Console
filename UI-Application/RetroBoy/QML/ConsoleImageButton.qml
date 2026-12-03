import QtQuick 2.15
import QtQuick.Controls 2.15

Button {
    id: root
    width: 160
    height: 160

    property url source: ""
    property int borderWidth: 2
    property int hoverBorderWidth: 4
    property int pressedBorderWidth: 5
    property color borderColor: "#64748b"
    property color hoverBorderColor: "#94a3b8"
    property color pressedBorderColor: "#4ade80"
    property color fillColor: "#e0e0e0"
    property color textColor: "black"

///////////////////////////////////   CIRCULAR PICTURE AND BORDER ///////////////////////////////////
    // Drawn as the background, which always fills the whole button.
    // (The contentItem gets shrunk by Button's padding, which would throw off the circle.)
    background: Item {

        // The PNG is already round with transparent corners, so no mask or
        // shader effect is needed. That keeps it working on Qt Quick's
        // software renderer, which can't draw shader effects.
        Image {
            anchors.fill: parent
            source: root.source
            fillMode: Image.PreserveAspectFit
            smooth: true
        }

        // The border sits on top of the picture's edge.
        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: "transparent"
            border.width: root.down ? root.pressedBorderWidth :
                          root.hovered || root.visualFocus ? root.hoverBorderWidth :
                          root.borderWidth
            border.color: root.down ? root.pressedBorderColor :
                          root.hovered || root.visualFocus ? root.hoverBorderColor :
                          root.borderColor
        }
    }
}
