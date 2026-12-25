#ifndef SMARTHOMECONTROLLER_H
#define SMARTHOMECONTROLLER_H

#include "../core/logging/LogBook.h"
#include "../core/scenes/Scene.h"

#include <QList>
#include <QObject>
#include <QString>
#include <QVariant>
#include <QVariantList>

#include <memory>

class Home;
class Room;

// QML-facing application service.  It owns the real model (Home, scenes and
// logging) and exposes a flat, string-error API that the drawer binds to.
class SmartHomeController : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QVariantList rooms READ rooms NOTIFY stateChanged)
    Q_PROPERTY(QVariantList devices READ devices NOTIFY stateChanged)
    Q_PROPERTY(QVariantList scenes READ scenes NOTIFY stateChanged)
    Q_PROPERTY(QVariantList logs READ logs NOTIFY logsChanged)
    Q_PROPERTY(QVariantList types READ types CONSTANT)
    Q_PROPERTY(QString logFilePath READ logFilePath CONSTANT)

public:
    explicit SmartHomeController(QObject* parent = nullptr);
    ~SmartHomeController() override;

    QVariantList rooms() const;
    QVariantList devices() const;
    QVariantList scenes() const;
    QVariantList logs() const;
    QVariantList types() const;
    QString logFilePath() const;

    Q_INVOKABLE QString addRoom(const QString& name);
    Q_INVOKABLE QString removeRoom(const QString& name);
    Q_INVOKABLE QString addDevice(
        const QString& roomName,
        const QString& type,
        const QString& id,
        const QString& name
    );
    Q_INVOKABLE QString removeDevice(const QString& id);
    Q_INVOKABLE QString setPower(const QString& id, bool powered);
    Q_INVOKABLE QString setValue(const QString& id, const QString& key, const QVariant& value);
    Q_INVOKABLE QString setRoomPower(const QString& name, bool powered);
    Q_INVOKABLE QString setAllPower(bool powered);
    Q_INVOKABLE QString toggleRoomLight(const QString& name);
    Q_INVOKABLE bool roomLit(const QString& name) const;

    Q_INVOKABLE QString addScene(const QString& name);
    Q_INVOKABLE QString setSceneEnabled(const QString& name, bool enabled);
    Q_INVOKABLE QString addAction(
        const QString& sceneName,
        const QString& deviceId,
        const QString& key,
        const QVariant& value
    );
    Q_INVOKABLE QString runScene(const QString& name);

    Q_INVOKABLE QString save(const QString& path);
    Q_INVOKABLE QString load(const QString& path);
    Q_INVOKABLE QString describe(const QString& id) const;
    Q_INVOKABLE QString describeRoom(const QString& name) const;
    Q_INVOKABLE QString describeHome() const;
    Q_INVOKABLE QString statistics() const;

signals:
    void stateChanged();
    void logsChanged();

private:
    void seedDemo();
    Scene* findScene(const QString& name);
    QString commit(const QString& message);
    QString fail(const QString& error);

    std::unique_ptr<Home> m_home;
    QList<Scene> m_scenes;
    LogBook m_log;
};

#endif // SMARTHOMECONTROLLER_H
