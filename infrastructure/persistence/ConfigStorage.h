#ifndef CONFIGSTORAGE_H
#define CONFIGSTORAGE_H

#include <QByteArray>
#include <QList>
#include <QString>

#include <memory>

class Home;
class Scene;

class ConfigStorage
{
public:
    static QByteArray serialize(const Home& home, const QList<Scene>& scenes);
    static bool save(
        const Home& home,
        const QList<Scene>& scenes,
        const QString& path,
        QString& error
    );
    static bool load(
        const QString& path,
        std::unique_ptr<Home>& home,
        QList<Scene>& scenes,
        QString& error
    );
};

#endif // CONFIGSTORAGE_H
