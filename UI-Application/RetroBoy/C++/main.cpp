#include "qapplication.h"
#include <iostream>
#include <QApplication>
#include <QQuickWindow>
#include "Headers/MainWindow.h"



int main(int argc, char* argv[])
{
    QQuickWindow::setSceneGraphBackend(QSGRendererInterface::Software);

    QApplication APP(argc,argv);

    MainWindow UI;

    UI.RunApp();

    return APP.exec();
}
