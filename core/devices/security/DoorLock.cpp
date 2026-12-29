#include "DoorLock.h"

#include <QVariantMap>

namespace
{
	QVariantList toVariantList(const QStringList& values)
	{
		QVariantList list;
		for (const QString& value : values)
			list.append(value);
		return list;
	}
}

DoorLock::DoorLock(
	const QString& id,
	const QString& name,
	QObject* parent
) : Device(id, name, parent)
{}

QString DoorLock::deviceType() const
{
	return QStringLiteral("DoorLock");
}

const QStringList& DoorLock::lockOptions()
{
	static const QStringList options{
		QStringLiteral("已上锁"),
		QStringLiteral("已解锁")
	};
	return options;
}

const QStringList& DoorLock::armOptions()
{
	static const QStringList options{
		QStringLiteral("布防"),
		QStringLiteral("撤防")
	};
	return options;
}

bool DoorLock::locked() const
{
	return m_locked;
}

bool DoorLock::armed() const
{
	return m_armed;
}

bool DoorLock::setPowered(bool powered)
{
	// Power represents the security module power; changing it never unlocks the door.
	return changePower(powered);
}

bool DoorLock::isAlertActive() const
{
	return !m_locked;
}

QString DoorLock::alertMessage() const
{
	return m_locked ? QString() : QStringLiteral("门未锁");
}

Device::MountingType DoorLock::mountingType() const
{
	return MountingType::Door;
}

bool DoorLock::defaultPoweredOn() const
{
	return true;
}

void DoorLock::setLocked(bool locked)
{
	if (m_locked == locked)
		return;

	m_locked = locked;
	emit lockedChanged();
}

void DoorLock::setArmed(bool armed)
{
	if (m_armed == armed)
		return;

	m_armed = armed;
	emit armedChanged();
}

bool DoorLock::parseLockState(const QVariant& value, bool& locked)
{
	if (value.typeId() == QMetaType::Bool)
	{
		locked = value.toBool();
		return true;
	}
	const QString text = value.toString().trimmed();
	if (text == QStringLiteral("已上锁") || text == QStringLiteral("上锁") || text == QStringLiteral("锁"))
	{
		locked = true;
		return true;
	}
	if (text == QStringLiteral("已解锁") || text == QStringLiteral("解锁") || text == QStringLiteral("开锁"))
	{
		locked = false;
		return true;
	}
	return false;
}

bool DoorLock::parseArmState(const QVariant& value, bool& armed)
{
	if (value.typeId() == QMetaType::Bool)
	{
		armed = value.toBool();
		return true;
	}
	const QString text = value.toString().trimmed();
	if (text == QStringLiteral("布防") || text == QStringLiteral("已布防"))
	{
		armed = true;
		return true;
	}
	if (text == QStringLiteral("撤防") || text == QStringLiteral("已撤防"))
	{
		armed = false;
		return true;
	}
	return false;
}

QVariantList DoorLock::tunableProperties() const
{
	QVariantMap lockProperty;
	lockProperty.insert(QStringLiteral("key"), QStringLiteral("locked"));
	lockProperty.insert(QStringLiteral("label"), QStringLiteral("门锁状态"));
	lockProperty.insert(QStringLiteral("value"), m_locked ? QStringLiteral("已上锁") : QStringLiteral("已解锁"));
	lockProperty.insert(QStringLiteral("options"), toVariantList(lockOptions()));

	QVariantMap armProperty;
	armProperty.insert(QStringLiteral("key"), QStringLiteral("armed"));
	armProperty.insert(QStringLiteral("label"), QStringLiteral("安防模式"));
	armProperty.insert(QStringLiteral("value"), m_armed ? QStringLiteral("布防") : QStringLiteral("撤防"));
	armProperty.insert(QStringLiteral("options"), toVariantList(armOptions()));

	return QVariantList{ lockProperty, armProperty };
}

bool DoorLock::validateAction(const QString& key, const QVariant& value, QString& error) const
{
	if (key == QStringLiteral("on") || key == QStringLiteral("power"))
	{
		bool powered = false;
		if (!parseOnOff(value, powered))
		{
			error = QStringLiteral("开关只能填 开 或 关");
			return false;
		}
		return true;
	}

	if (key == QStringLiteral("locked") || key == QStringLiteral("lock"))
	{
		bool lockedValue = true;
		if (!parseLockState(value, lockedValue))
		{
			error = QStringLiteral("可选值：已上锁/已解锁");
			return false;
		}
		return true;
	}

	if (key == QStringLiteral("armed") || key == QStringLiteral("arm"))
	{
		bool armedValue = true;
		if (!parseArmState(value, armedValue))
		{
			error = QStringLiteral("可选值：布防/撤防");
			return false;
		}
		return true;
	}

	error = QStringLiteral("该属性不可设置");
	return false;
}

bool DoorLock::applyAction(const QString& key, const QVariant& value, QString& error)
{
	if (!validateAction(key, value, error))
		return false;

	if (!online())
	{
		error = QStringLiteral("设备离线：") + id();
		return false;
	}

	if (key == QStringLiteral("on") || key == QStringLiteral("power"))
	{
		bool powered = false;
		parseOnOff(value, powered);
		if (!setPowered(powered))
		{
			error = QStringLiteral("设备离线：") + id();
			return false;
		}
		return true;
	}

	if (key == QStringLiteral("locked") || key == QStringLiteral("lock"))
	{
		bool lockedValue = true;
		parseLockState(value, lockedValue);
		setLocked(lockedValue);
		return true;
	}

	bool armedValue = true;
	parseArmState(value, armedValue);
	setArmed(armedValue);
	return true;
}

QString DoorLock::describe() const
{
	return QStringLiteral("%1 %2（%3）%4，%5，%6")
		.arg(
			id(),
			name(),
			room(),
			powered() ? QStringLiteral("开启") : QStringLiteral("待机"),
			m_locked ? QStringLiteral("已上锁") : QStringLiteral("已解锁"),
			m_armed ? QStringLiteral("布防") : QStringLiteral("撤防")
		);
}
