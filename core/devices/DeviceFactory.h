#ifndef DEVICEFACTORY_H
#define DEVICEFACTORY_H

#include <QString>
#include <QStringList>

class Device;

class DeviceFactory
{
public:
    static Device* create(
        const QString& type,
        const QString& id,
        const QString& name,
        QString* error = nullptr
    );
    static QStringList supportedTypes();
    static QString displayName(const QString& type);
};

#endif // DEVICEFACTORY_H
