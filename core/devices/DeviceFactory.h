#ifndef DEVICEFACTORY_H
#define DEVICEFACTORY_H

#include "base/Device.h"

#include <QString>
#include <QStringList>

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
    static QString canonicalType(const QString& type);
    static QString displayName(const QString& type);
    static Device::MountingType mountingType(const QString& type);
    static bool defaultPoweredOn(const QString& type);
};

#endif // DEVICEFACTORY_H
