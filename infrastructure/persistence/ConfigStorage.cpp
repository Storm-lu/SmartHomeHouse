#include "ConfigStorage.h"

#include "../../core/devices/base/Device.h"
#include "../../core/home/Home.h"
#include "../../core/rooms/Room.h"
#include "../../core/scenes/Scene.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonParseError>
#include <QJsonValue>
#include <QSet>
#include <QVariantList>
#include <QVariantMap>

namespace
{
	QJsonArray serializeScenes(const QList<Scene>& scenes)
	{
		QJsonArray result;
		for (const Scene& scene : scenes)
		{
			const QVariantMap variant = scene.toVariant();
			QJsonObject object;
			object.insert(QStringLiteral("name"), variant.value(QStringLiteral("name")).toString());
			object.insert(QStringLiteral("enabled"), variant.value(QStringLiteral("enabled")).toBool());
			object.insert(QStringLiteral("runs"), variant.value(QStringLiteral("runs")).toInt());

			QJsonArray actions;
			for (const QVariant& actionVariant : variant.value(QStringLiteral("actions")).toList())
			{
				const QVariantMap action = actionVariant.toMap();
				QJsonObject actionObject;
				actionObject.insert(QStringLiteral("device"), action.value(QStringLiteral("device")).toString());
				actionObject.insert(QStringLiteral("key"), action.value(QStringLiteral("key")).toString());
				actionObject.insert(QStringLiteral("value"), QJsonValue::fromVariant(action.value(QStringLiteral("value"))));
				actions.append(actionObject);
			}
			object.insert(QStringLiteral("actions"), actions);
			result.append(object);
		}
		return result;
	}

	void setFormatError(QString& error, const QString& message)
	{
		error = QStringLiteral("文件格式错误：") + message;
	}
}

QByteArray ConfigStorage::serialize(const Home& home, const QList<Scene>& scenes)
{
	QJsonArray roomArray;
	for (const Room* room : home.rooms())
	{
		QJsonObject roomObject;
		roomObject.insert(QStringLiteral("name"), room->name());

		QJsonArray deviceArray;
		for (const Device* device : room->devices())
		{
			QJsonObject deviceObject;
			deviceObject.insert(QStringLiteral("id"), device->id());
			deviceObject.insert(QStringLiteral("name"), device->name());
			deviceObject.insert(QStringLiteral("type"), device->deviceType());
			deviceObject.insert(QStringLiteral("powered"), device->powered());

			QJsonObject properties;
			for (const QVariant& propertyVariant : device->tunableProperties())
			{
				const QVariantMap property = propertyVariant.toMap();
				if (property.value(QStringLiteral("readOnly")).toBool())
					continue;
				properties.insert(
					property.value(QStringLiteral("key")).toString(),
					QJsonValue::fromVariant(property.value(QStringLiteral("value")))
				);
			}
			deviceObject.insert(QStringLiteral("properties"), properties);
			deviceArray.append(deviceObject);
		}

		roomObject.insert(QStringLiteral("devices"), deviceArray);
		roomArray.append(roomObject);
	}

	QJsonObject root;
	root.insert(QStringLiteral("format"), QStringLiteral("SmartHomeHouse"));
	root.insert(QStringLiteral("version"), 1);
	root.insert(QStringLiteral("rooms"), roomArray);
	root.insert(QStringLiteral("scenes"), serializeScenes(scenes));
	return QJsonDocument(root).toJson(QJsonDocument::Indented);
}

bool ConfigStorage::save(
	const Home& home,
	const QList<Scene>& scenes,
	const QString& path,
	QString& error
)
{
	const QString target = path.trimmed();
	if (target.isEmpty())
	{
		error = QStringLiteral("保存路径不能为空");
		return false;
	}

	const QFileInfo info(target);
	if (!QDir().mkpath(info.absolutePath()))
	{
		error = QStringLiteral("无法写入文件：") + target;
		return false;
	}

	QFile file(target);
	if (!file.open(QIODevice::WriteOnly | QIODevice::Truncate))
	{
		error = QStringLiteral("无法写入文件：") + target + QStringLiteral("（") + file.errorString() + QStringLiteral("）");
		return false;
	}

	const QByteArray bytes = serialize(home, scenes);
	const qint64 written = file.write(bytes);
	file.close();
	if (written != bytes.size())
	{
		error = QStringLiteral("无法写入文件：") + target + QStringLiteral("（") + file.errorString() + QStringLiteral("）");
		return false;
	}
	return true;
}

bool ConfigStorage::load(
	const QString& path,
	std::unique_ptr<Home>& home,
	QList<Scene>& scenes,
	QString& error
)
{
	const QString target = path.trimmed();
	QFile file(target);
	if (target.isEmpty() || !file.exists())
	{
		error = QStringLiteral("文件不存在：") + target;
		return false;
	}
	if (!file.open(QIODevice::ReadOnly))
	{
		error = QStringLiteral("无法读取文件：") + target + QStringLiteral("（") + file.errorString() + QStringLiteral("）");
		return false;
	}
	const QByteArray bytes = file.readAll();
	file.close();

	QJsonParseError parseError;
	const QJsonDocument document = QJsonDocument::fromJson(bytes, &parseError);
	if (parseError.error != QJsonParseError::NoError)
	{
		setFormatError(error, parseError.errorString());
		return false;
	}
	if (!document.isObject())
	{
		setFormatError(error, QStringLiteral("根节点应为对象"));
		return false;
	}

	const QJsonObject root = document.object();
	if (root.value(QStringLiteral("format")).toString() != QStringLiteral("SmartHomeHouse")
		|| root.value(QStringLiteral("version")).toInt() != 1)
	{
		setFormatError(error, QStringLiteral("格式标识或版本不受支持"));
		return false;
	}
	if (!root.value(QStringLiteral("rooms")).isArray())
	{
		setFormatError(error, QStringLiteral("缺少 rooms 数组"));
		return false;
	}
	if (!root.value(QStringLiteral("scenes")).isArray())
	{
		setFormatError(error, QStringLiteral("缺少 scenes 数组"));
		return false;
	}

	// Work on temporary containers; the caller's model is replaced only when
	// the whole document has passed validation.
	auto newHome = std::make_unique<Home>();
	for (const QJsonValue& roomValue : root.value(QStringLiteral("rooms")).toArray())
	{
		if (!roomValue.isObject())
		{
			setFormatError(error, QStringLiteral("房间项应为对象"));
			return false;
		}
		const QJsonObject roomObject = roomValue.toObject();
		const QJsonValue roomNameValue = roomObject.value(QStringLiteral("name"));
		if (!roomNameValue.isString() || roomNameValue.toString().trimmed().isEmpty())
		{
			setFormatError(error, QStringLiteral("房间名称无效"));
			return false;
		}
		const QString roomName = roomNameValue.toString().trimmed();
		QString operationError;
		if (!newHome->addRoom(roomName, &operationError))
		{
			error = QStringLiteral("加载失败：") + operationError;
			return false;
		}

		const QJsonValue devicesValue = roomObject.value(QStringLiteral("devices"));
		if (!devicesValue.isArray())
		{
			setFormatError(error, QStringLiteral("房间的 devices 应为数组"));
			return false;
		}
		for (const QJsonValue& deviceValue : devicesValue.toArray())
		{
			if (!deviceValue.isObject())
			{
				setFormatError(error, QStringLiteral("设备项应为对象"));
				return false;
			}
			const QJsonObject deviceObject = deviceValue.toObject();
			const QJsonValue idValue = deviceObject.value(QStringLiteral("id"));
			const QJsonValue nameValue = deviceObject.value(QStringLiteral("name"));
			const QJsonValue typeValue = deviceObject.value(QStringLiteral("type"));
			if (!idValue.isString() || !nameValue.isString() || !typeValue.isString())
			{
				setFormatError(error, QStringLiteral("设备缺少 id、name 或 type"));
				return false;
			}
			const QString id = idValue.toString().trimmed();
			const QString name = nameValue.toString().trimmed();
			if (id.isEmpty() || name.isEmpty() || typeValue.toString().trimmed().isEmpty())
			{
				setFormatError(error, QStringLiteral("设备的 id、name 或 type 为空"));
				return false;
			}
			if (!newHome->addDevice(roomName, typeValue.toString(), id, name, &operationError))
			{
				error = QStringLiteral("加载失败：") + operationError;
				return false;
			}

			Device* device = newHome->findDevice(id);
			if (deviceObject.contains(QStringLiteral("powered")))
			{
				const QJsonValue poweredValue = deviceObject.value(QStringLiteral("powered"));
				if (!poweredValue.isBool())
				{
					setFormatError(error, QStringLiteral("设备的 powered 应为布尔值"));
					return false;
				}
				if (!device->setPowered(poweredValue.toBool()))
				{
					error = QStringLiteral("加载失败：设备离线：") + id;
					return false;
				}
			}

			if (deviceObject.contains(QStringLiteral("properties")))
			{
				const QJsonValue propertiesValue = deviceObject.value(QStringLiteral("properties"));
				if (!propertiesValue.isObject())
				{
					setFormatError(error, QStringLiteral("设备的 properties 应为对象"));
					return false;
				}
				const QJsonObject properties = propertiesValue.toObject();
				for (auto it = properties.constBegin(); it != properties.constEnd(); ++it)
				{
					const QVariant value = it.value().toVariant();
					QString actionError;
					if (!device->validateAction(it.key(), value, actionError))
					{
						error = QStringLiteral("加载失败：") + id + QStringLiteral(" ") + actionError;
						return false;
					}
					if (!device->applyAction(it.key(), value, actionError))
					{
						error = QStringLiteral("加载失败：") + id + QStringLiteral(" ") + actionError;
						return false;
					}
				}
			}
		}
	}

	QList<Scene> newScenes;
	QSet<QString> sceneNames;
	for (const QJsonValue& sceneValue : root.value(QStringLiteral("scenes")).toArray())
	{
		if (!sceneValue.isObject())
		{
			setFormatError(error, QStringLiteral("场景项应为对象"));
			return false;
		}
		const QJsonObject sceneObject = sceneValue.toObject();
		const QJsonValue sceneNameValue = sceneObject.value(QStringLiteral("name"));
		if (!sceneNameValue.isString() || sceneNameValue.toString().trimmed().isEmpty())
		{
			setFormatError(error, QStringLiteral("场景名称无效"));
			return false;
		}
		const QString sceneName = sceneNameValue.toString().trimmed();
		if (sceneNames.contains(sceneName))
		{
			error = QStringLiteral("加载失败：场景名重复：") + sceneName;
			return false;
		}
		sceneNames.insert(sceneName);

		bool enabled = true;
		if (sceneObject.contains(QStringLiteral("enabled")))
		{
			if (!sceneObject.value(QStringLiteral("enabled")).isBool())
			{
				setFormatError(error, QStringLiteral("场景的 enabled 应为布尔值"));
				return false;
			}
			enabled = sceneObject.value(QStringLiteral("enabled")).toBool();
		}

		int runCount = 0;
		if (sceneObject.contains(QStringLiteral("runs")))
		{
			const QJsonValue runsValue = sceneObject.value(QStringLiteral("runs"));
			const double runs = runsValue.toDouble(-1.0);
			if (!runsValue.isDouble() || runs < 0.0 || runs > 1000000000.0 || runs != qRound(runs))
			{
				setFormatError(error, QStringLiteral("场景的 runs 应为非负整数"));
				return false;
			}
			runCount = qRound(runs);
		}

		const QJsonValue actionsValue = sceneObject.value(QStringLiteral("actions"));
		if (!actionsValue.isArray())
		{
			setFormatError(error, QStringLiteral("场景的 actions 应为数组"));
			return false;
		}

		Scene scene(sceneName);
		scene.setEnabled(enabled);
		scene.setRunCount(runCount);
		for (const QJsonValue& actionValue : actionsValue.toArray())
		{
			if (!actionValue.isObject())
			{
				setFormatError(error, QStringLiteral("场景动作应为对象"));
				return false;
			}
			const QJsonObject actionObject = actionValue.toObject();
			const QJsonValue deviceValue = actionObject.value(QStringLiteral("device"));
			const QJsonValue keyValue = actionObject.value(QStringLiteral("key"));
			if (!deviceValue.isString() || !keyValue.isString()
				|| deviceValue.toString().trimmed().isEmpty() || keyValue.toString().isEmpty())
			{
				setFormatError(error, QStringLiteral("场景动作缺少 device 或 key"));
				return false;
			}
			if (!actionObject.contains(QStringLiteral("value")))
			{
				setFormatError(error, QStringLiteral("场景动作缺少 value"));
				return false;
			}

			const QString deviceId = deviceValue.toString().trimmed();
			const QString key = keyValue.toString();
			const QVariant value = actionObject.value(QStringLiteral("value")).toVariant();
			Device* device = newHome->findDevice(deviceId);
			if (device)
			{
				QString actionError;
				if (!device->validateAction(key, value, actionError))
				{
					error = QStringLiteral("加载失败：") + actionError;
					return false;
				}
			}
			scene.addAction(deviceId, key, value);
		}
		newScenes.append(scene);
	}

	home = std::move(newHome);
	scenes = newScenes;
	return true;
}
