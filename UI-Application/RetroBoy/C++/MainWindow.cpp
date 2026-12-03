#include "Headers/MainWindow.h"
#include "qquickwidget.h"







void MainWindow::RunApp(void)
{

    QQuickWidget *RetroBoyWidget = new QQuickWidget;
    
    RetroBoyWidget->setSource(QUrl("qrc:/RetroBoy.qml"));

    RetroBoyWidget->setResizeMode(QQuickWidget::SizeRootObjectToView);

    RetroBoyWidget->show();
}   




