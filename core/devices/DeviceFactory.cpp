#include "DeviceFactory.h"

#include "climate/AirConditioner.h"
#include "climate/AirPurifier.h"
#include "climate/CeilingFan.h"
#include "curtains/Curtain.h"
#include "lighting/Light.h"
#include "media/SmartTV.h"
#include "security/DoorLock.h"
#include "sensors/Sensor.h"

#include <QVector>
#include <memory>

namespace
{
	using CreatorFn = Device* (*)(const QString& id, const QString& name);

	struct DeviceSpec
	{
		QString type;
		QStringList aliases;
		QString label;
		Device::MountingType mounting;
		bool defaultPowered;
		CreatorFn creator;
	};

	const QVector<DeviceSpec>& registry()
	{
		static const QVector<DeviceSpec> specs{
			{
				QStringLiteral("Light"),
				{ QStringLiteral("light") },
				QStringLiteral("灯"),
				Device::MountingType::Ceiling,
				true,
				[](const QString& id, const QString& name) -> Device* { return new Light(id, name); }
			},
			{
				QStringLiteral("AirConditioner"),
				{ QStringLiteral("ac") },
				QStringLiteral("空调"),
				Device::MountingType::Wall,
				false,
				[](const QString& id, const QString& name) -> Device* { return new AirConditioner(id, name); }
			},
			{
				QStringLiteral("Curtain"),
				{ QStringLiteral("curtain") },
				QStringLiteral("窗帘"),
				Device::MountingType::Window,
				false,
				[](const QString& id, const QString& name) -> Device* { return new Curtain(id, name); }
			},
			{
				QStringLiteral("Sensor"),
				{ QStringLiteral("sensor") },
				QStringLiteral("温度传感器"),
				Device::MountingType::Wall,
				false,
				[](const QString& id, const QString& name) -> Device* { return new Sensor(id, name); }
			},
			{
				QStringLiteral("DoorLock"),
				{ QStringLiteral("doorlock"), QStringLiteral("lock") },
				QStringLiteral("门锁"),
				Device::MountingType::Door,
				true,
				[](const QString& id, const QString& name) -> Device* { return new DoorLock(id, name); }
			},
			{
				QStringLiteral("CeilingFan"),
				{ QStringLiteral("fan"), QStringLiteral("ceilingfan") },
				QStringLiteral("吊扇"),
				Device::MountingType::Ceiling,
				false,
				[](const QString& id, const QString& name) -> Device* { return new CeilingFan(id, name); }
			},
			{
				QStringLiteral("SmartTV"),
				{ QStringLiteral("tv"), QStringLiteral("smarttv") },
				QStringLiteral("电视"),
				Device::MountingType::Wall,
				false,
				[](const QString& id, const QString& name) -> Device* { return new SmartTV(id, name); }
			},
			{
				QStringLiteral("AirPurifier"),
				{ QStringLiteral("purifier"), QStringLiteral("airpurifier") },
				QStringLiteral("空气净化器"),
				Device::MountingType::Floor,
				false,
				[](const QString& id, const QString& name) -> Device* { return new AirPurifier(id, name); }
			}
		};
		return specs;
	}

	const DeviceSpec* findSpec(const QString& type)
	{
		const QString trimmed = type.trimmed();
		for (const DeviceSpec& spec : registry())
		{
			if (trimmed.compare(spec.type, Qt::CaseInsensitive) == 0)
				return &spec;
			for (const QString& alias : spec.aliases)
			{
				if (trimmed.compare(alias, Qt::CaseInsensitive) == 0)
					return &spec;
			}
		}
		return nullptr;
	}
}

QStringList DeviceFactory::supportedTypes()
{
	QStringList result;
	for (const DeviceSpec& spec : registry())
		result.append(spec.type);
	return result;
}

QString DeviceFactory::canonicalType(const QString& type)
{
	const DeviceSpec* spec = findSpec(type);
	return spec ? spec->type : QString();
}

QString DeviceFactory::displayName(const QString& type)
{
	const DeviceSpec* spec = findSpec(type);
	return spec ? spec->label : QString();
}

Device::MountingType DeviceFactory::mountingType(const QString& type)
{
	const DeviceSpec* spec = findSpec(type);
	return spec ? spec->mounting : Device::MountingType::Floor;
}

bool DeviceFactory::defaultPoweredOn(const QString& type)
{
	const DeviceSpec* spec = findSpec(type);
	return spec ? spec->defaultPowered : false;
}

Device* DeviceFactory::create(
	const QString& type,
	const QString& id,
	const QString& name,
	QString* error
)
{
	const DeviceSpec* spec = findSpec(type);
	if (spec)
		return spec->creator(id, name);

	if (error)
		*error = QStringLiteral("不支持的设备类型：") + type;
	return nullptr;
}
