#include "LayoutItemFactory.h"

#include "DevicePlacementItem.h"
#include "OpeningItem.h"
#include "RoomItem.h"
#include "WallItem.h"

#include <QUuid>

QStringList LayoutItemFactory::supportedItemTypes()
{
	return {
		QStringLiteral("room"),
		QStringLiteral("wall"),
		QStringLiteral("opening"),
		QStringLiteral("device")
	};
}

QString LayoutItemFactory::newId(const QString& prefix)
{
	const QString raw = QUuid::createUuid().toString(QUuid::Id128).left(8);
	return prefix.isEmpty() ? raw : (prefix + QStringLiteral("_") + raw);
}

std::unique_ptr<LayoutItem> LayoutItemFactory::create(
	const QString& itemType,
	const QString& id,
	QString* error
)
{
	const QString type = itemType.trimmed().toLower();
	const QString resolvedId = id.trimmed().isEmpty() ? newId(type) : id.trimmed();

	if (type == QStringLiteral("room"))
		return std::make_unique<RoomItem>(resolvedId);
	if (type == QStringLiteral("wall"))
		return std::make_unique<WallItem>(resolvedId);
	if (type == QStringLiteral("opening") || type == QStringLiteral("door"))
		return std::make_unique<OpeningItem>(resolvedId, QStringLiteral("door"));
	if (type == QStringLiteral("window"))
		return std::make_unique<OpeningItem>(resolvedId, QStringLiteral("window"));
	if (type == QStringLiteral("device"))
		return std::make_unique<DevicePlacementItem>(resolvedId);

	if (error)
		*error = QStringLiteral("不支持的布局元素类型：") + itemType;
	return nullptr;
}

std::unique_ptr<LayoutItem> LayoutItemFactory::createFromJson(
	const QString& itemType,
	const QJsonObject& obj,
	QString& error
)
{
	auto item = create(itemType, QStringLiteral("tmp"), &error);
	if (!item)
		return nullptr;
	if (!item->fromJson(obj, error))
		return nullptr;
	return item;
}
