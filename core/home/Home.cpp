#include "Home.h"

#include "../devices/DeviceFactory.h"
#include "../devices/base/Device.h"
#include "../rooms/Room.h"

#include <QStringList>

Home::Home(QObject* parent)
	: QObject(parent)
{}

Home::~Home()
{
	for (Room* room : m_rooms)
		delete room;
	m_rooms.clear();
}

const QList<Room*>& Home::rooms() const
{
	return m_rooms;
}

Room* Home::findRoom(const QString& name) const
{
	const QString target = name.trimmed();
	for (Room* room : m_rooms)
	{
		if (room->name() == target)
			return room;
	}
	return nullptr;
}

Device* Home::findDevice(const QString& id) const
{
	const QString target = id.trimmed();
	for (Room* room : m_rooms)
	{
		for (Device* device : room->devices())
		{
			if (device->id() == target)
				return device;
		}
	}
	return nullptr;
}

bool Home::addRoom(const QString& name, QString* error)
{
	const QString trimmed = name.trimmed();
	if (trimmed.isEmpty() || findRoom(trimmed))
	{
		if (error)
			*error = QStringLiteral("房间名为空或已存在");
		return false;
	}

	m_rooms.append(new Room(trimmed, this));
	return true;
}

bool Home::removeRoom(const QString& name, QString* error)
{
	Room* room = findRoom(name);
	if (!room)
	{
		if (error)
			*error = QStringLiteral("房间不存在：") + name;
		return false;
	}

	m_rooms.removeOne(room);
	delete room;
	return true;
}

bool Home::addDevice(
	const QString& roomName,
	const QString& type,
	const QString& id,
	const QString& name,
	QString* error
)
{
	const QString trimmedId = id.trimmed();
	const QString trimmedName = name.trimmed();
	Room* room = findRoom(roomName);
	QString typeError;
	Device* device = DeviceFactory::create(type, trimmedId, trimmedName, &typeError);

	if (!room || !device)
	{
		delete device;
		if (error)
			*error = QStringLiteral("房间或类型无效");
		return false;
	}

	if (trimmedId.isEmpty() || trimmedName.isEmpty())
	{
		delete device;
		if (error)
			*error = QStringLiteral("ID 和名称不能为空");
		return false;
	}

	if (findDevice(trimmedId))
	{
		delete device;
		if (error)
			*error = QStringLiteral("设备 ID 冲突：") + trimmedId;
		return false;
	}

	room->addDevice(device);
	return true;
}

bool Home::removeDevice(const QString& id, QString* error)
{
	const QString target = id.trimmed();
	if (target.isEmpty())
	{
		if (error)
			*error = QStringLiteral("设备 ID 不能为空");
		return false;
	}

	for (Room* room : m_rooms)
	{
		if (room->removeDevice(target))
			return true;
	}

	if (error)
		*error = QStringLiteral("设备 ID 不存在：") + target;
	return false;
}

bool Home::applyDeviceAction(
	const QString& id,
	const QString& key,
	const QVariant& value,
	QString* error
)
{
	Device* device = findDevice(id);
	if (!device)
	{
		if (error)
			*error = QStringLiteral("设备 ID 不存在：") + id;
		return false;
	}

	QString actionError;
	if (!device->applyAction(key, value, actionError))
	{
		if (error)
			*error = actionError.isEmpty() ? QStringLiteral("设备离线：") + device->id() : actionError;
		return false;
	}
	return true;
}

bool Home::setDevicePower(const QString& id, bool powered, QString* error)
{
	Device* device = findDevice(id);
	if (!device)
	{
		if (error)
			*error = QStringLiteral("设备 ID 不存在：") + id;
		return false;
	}

	if (!device->setPowered(powered))
	{
		if (error)
			*error = QStringLiteral("设备离线：") + device->id();
		return false;
	}
	return true;
}

bool Home::setRoomPower(const QString& roomName, bool powered, QString* error)
{
	Room* room = findRoom(roomName);
	if (!room)
	{
		if (error)
			*error = QStringLiteral("房间不存在：") + roomName;
		return false;
	}
	return room->setAllPower(powered, error);
}

bool Home::setAllPower(bool powered, QString* error)
{
	for (Room* room : m_rooms)
	{
		if (!room->setAllPower(powered, error))
			return false;
	}
	return true;
}

int Home::deviceCount() const
{
	int count = 0;
	for (const Room* room : m_rooms)
		count += room->deviceCount();
	return count;
}

int Home::activeDeviceCount() const
{
	int count = 0;
	for (const Room* room : m_rooms)
		count += room->activeDeviceCount();
	return count;
}

bool Home::hasActiveLight(const QString& roomName) const
{
	const Room* room = findRoom(roomName);
	return room && room->hasActiveLight();
}

QString Home::describeRoom(const QString& roomName) const
{
	const Room* room = findRoom(roomName);
	if (!room)
		return QStringLiteral("房间不存在：") + roomName;
	return room->describe();
}

QString Home::describeHome() const
{
	QStringList descriptions;
	for (const Room* room : m_rooms)
		descriptions.append(room->describe());
	return descriptions.join(QStringLiteral("\n"));
}
