#include <QGuiApplication>
#include <QIcon>
#include <QQmlApplicationEngine>
#include <QQuickStyle>

using namespace Qt::StringLiterals;

int main(int argc, char *argv[]) {
    QGuiApplication app(argc, argv);
    QCoreApplication::setOrganizationName(u"NopteCam"_s);
    QCoreApplication::setApplicationName(u"NopteCam"_s);
    app.setWindowIcon(QIcon(u":/NopteCam/resources/icons/app-icon.svg"_s));

    QQuickStyle::setStyle(u"Basic"_s);

    QQmlApplicationEngine engine;
    const QUrl url(u"qrc:/NopteCam/Main.qml"_s);
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreated,
                     &app, [url](QObject *obj, const QUrl &objUrl) {
        if (!obj && url == objUrl)
            QCoreApplication::exit(-1);
    }, Qt::QueuedConnection);
    engine.load(url);

    if (engine.rootObjects().isEmpty())
        return -1;

    return app.exec();
}
