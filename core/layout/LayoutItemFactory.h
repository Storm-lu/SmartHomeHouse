#ifndef LAYOUTITEMFACTORY_H
#define LAYOUTITEMFACTORY_H

#include "LayoutItem.h"

#include <QJsonObject>
#include <QString>
#include <QStringList>

#include <memory>

// Factory responsible for creating concrete LayoutItem subclasses by type key
// or deserializing them from JSON objects.
class LayoutItemFactory
{
public:
	static std::unique_ptr<LayoutItem> create(
		const QString& itemType,
		const QString& id = QString(),
		QString* error = nullptr
	);
	static std::unique_ptr<LayoutItem> createFromJson(
		const QString& itemType,
		const QJsonObject& obj,
		QString& error
	);
	static QStringList supportedItemTypes();
	static QString newId(const QString& prefix = QString());
};

#endif // LAYOUTITEMFACTORY_H
