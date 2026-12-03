import QtQuick 2.15
import QtQuick.Controls 2.15

Rectangle {
    x: 0
    y: 0
    width: 320 
    height: 240
    color: "lightblue"
Item {

    //width: 480
    width: 320 
    //height: 320
    height: 240
//////////////////////////////  PLUG IN StatusBar  /////////////////////////////////////////// 
    StatusBar {
        x: 0
        y: 0
        width: 320 
        height: 20
        }
/////////////////////////// PLUG IN Settings Button ///////////////////////////////////////// 
    SettingsButton {
            x: 10
            y: 50 
            width: 55
            height: 20 
        }
///////////////////////////// PLUG IN Console Button /////////////////////////////////////// 
    ConsoleImageButton {
            x: 100
            y: 100
            width: 120
            height: 120 
            source: "qrc:console-images/70sComputer.png"
        }

    }

}

