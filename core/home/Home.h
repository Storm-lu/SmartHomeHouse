#ifndef HOME_H
#define HOME_H

#include <QList>
#include <QObject>
#include <QString>
#include <QVariant>

class Device;
class Room;

class Home : public QObject
{
    Q_OBJECT
public:
    explicit Home(QObject* parent = nullptr);
    ~Home() override;

    const QList<Room*>& rooms() const;
    Room* findRoom(const QString& name) const;
    Device* findDevice(const QString& id) const;

    bool addRoom(const QString& name, QString* error = nullptr);
    bool removeRoom(const QString& name, QString* error = nullptr);
    bool addDevice(
        const QString& roomName,
        const QString& type,
        const QString& id,
        const QString& name,
        QString* error = nullptr
    );
    bool removeDevice(const QString& id, QString* error = nullptr);

    bool applyDeviceAction(
        const QString& id,
        const QString& key,
        const QVariant& value,
        QString* error = nullptr
    );
    bool setDevicePower(const QString& id, bool powered, QString* error = nullptr);
    bool setRoomPower(const QString& roomName, bool powered, QString* error = nullptr);
    bool setAllPower(bool powered, QString* error = nullptr);

    int deviceCount() const;
    int activeDeviceCount() const;
    bool hasActiveLight(const QString& roomName) const;
    QString describeRoom(const QString& roomName) const;
    QString describeHome() const;

private:
    QList<Room*> m_rooms;
};

#endif // HOME_H
