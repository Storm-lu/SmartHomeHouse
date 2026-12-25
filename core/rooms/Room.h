#ifndef ROOM_H
#define ROOM_H

#include <QList>
#include <QObject>
#include <QString>

class Device;

class Room : public QObject
{
    Q_OBJECT
public:
    explicit Room(const QString& name, QObject* parent = nullptr);
    ~Room() override;

    QString name() const;
    const QList<Device*>& devices() const;
    int deviceCount() const;
    int activeDeviceCount() const;
    bool hasActiveLight() const;

    // Takes ownership and assigns the device to this room.
    bool addDevice(Device* device);
    bool removeDevice(const QString& id);
    bool setAllPower(bool powered, QString* error = nullptr);
    bool setLightPower(bool powered, QString* error = nullptr);
    QString describe() const;

private:
    QString m_name;
    QList<Device*> m_devices;
};

#endif // ROOM_H
