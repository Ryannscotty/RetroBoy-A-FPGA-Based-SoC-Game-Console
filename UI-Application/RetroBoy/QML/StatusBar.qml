import QtQuick 2.15
import QtQuick.Controls 2.15


 Rectangle {
            x: 0
            y: 0
            width: 320 
            height: 20
            color: "black"

            Text {
                x: 0 
                y: 0 
                text: "WiFi:"
                color: "white"
                font.family: "Helvetica"
                font.pixelSize: 15
            }

            Text {
                anchors.right: parent.right
                anchors.rightMargin: 30
                text: "BATTERY:"
                color: "white"
                font.family: "Helvetica"
                font.pixelSize: 15
            }
        }




















































