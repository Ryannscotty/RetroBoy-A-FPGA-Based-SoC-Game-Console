QT += quickwidgets  

TARGET = RetroBoy

RESOURCES += qml.qrc

SOURCES +=  ../C++/main.cpp \
            ../C++/MainWindow.cpp

HEADERS += ../C++/Headers/MainWindow.h

target.path = /usr/bin 

INSTALLS += target 

