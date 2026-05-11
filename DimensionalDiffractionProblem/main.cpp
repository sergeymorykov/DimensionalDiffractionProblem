#include <QApplication>
#include <QIcon>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickStyle>
#include <QtQml/qqml.h>

#include "OneDim/DiffractionSolver.h"
#include "TwoDim/TwoDimensionalDiffractionSolver.h"
#include "TwoDim/HeatmapImageProvider.h"

int main(int argc, char *argv[])
{
#if defined(Q_OS_WIN) && QT_VERSION_CHECK(5, 6, 0) <= QT_VERSION && QT_VERSION < QT_VERSION_CHECK(6, 0, 0)
    QCoreApplication::setAttribute(Qt::AA_EnableHighDpiScaling);
#endif

    QQuickStyle::setStyle("Material");
    QApplication app(argc, argv);
    app.setWindowIcon(QIcon(QStringLiteral(":/qt/qml/dimensionaldiffractionproblem/icons/app_icon.svg")));

    qmlRegisterType<DiffractionSolver>("OneDimensionalDiffractionProblem", 1, 0, "DiffractionSolver");
    qmlRegisterType<TwoDimensionalDiffractionSolver>("twodimensionaldiffractionproblem", 1, 0, "DiffractionSolver");

    QQmlApplicationEngine engine;
    engine.addImageProvider(QLatin1String("heatmap"), new HeatmapImageProvider());

    engine.load(QUrl(QStringLiteral("qrc:/qt/qml/dimensionaldiffractionproblem/main.qml")));
    if (engine.rootObjects().isEmpty())
        return -1;

    return app.exec();
}
