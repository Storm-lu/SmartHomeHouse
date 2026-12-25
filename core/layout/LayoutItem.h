#ifndef LAYOUTITEM_H
#define LAYOUTITEM_H

#include "LayoutTypes.h"

#include <QJsonObject>
#include <QString>
#include <QVariant>
#include <QVariantMap>

#include <memory>

// Abstract base class for all spatial items inside a HouseDocument.
// Strictly depends on Qt6::Core only (no QColor/QVector3D/QPolygonF).
class LayoutItem
{
public:
	explicit LayoutItem(
		const QString& id = QString(),
		const QString& name = QString()
	);
	virtual ~LayoutItem() = default;

	LayoutItem(const LayoutItem&) = default;
	LayoutItem& operator=(const LayoutItem&) = default;
	LayoutItem(LayoutItem&&) = default;
	LayoutItem& operator=(LayoutItem&&) = default;

	QString id() const;
	void setId(const QString& id);

	QString name() const;
	void setName(const QString& name);

	double x() const;
	double y() const;
	virtual void setPosition(double x, double y);

	double rotation() const;
	void setRotation(double degrees);

	virtual void translate(double dx, double dy);

	// Polymorphic contract implemented by concrete layout items.
	virtual QString itemType() const = 0;
	virtual std::unique_ptr<LayoutItem> clone() const = 0;
	virtual QJsonObject toJson() const = 0;
	virtual bool fromJson(const QJsonObject& obj, QString& error) = 0;
	virtual LayoutRect boundingBox() const = 0;
	virtual bool containsPoint(double px, double py, double tolerance = 0.15) const = 0;
	virtual QVariantMap toVariantMap() const;
	virtual bool applyProperty(const QString& key, const QVariant& value, QString& error);

protected:
	static bool readFiniteDouble(
		const QJsonValue& value,
		const QString& fieldName,
		double& out,
		QString& error
	);
	static bool readVariantDouble(
		const QVariant& value,
		const QString& fieldName,
		double& out,
		QString& error
	);
	static bool isValidHexColor(const QString& color);
	static double normalizeAngle(double degrees);

	QString m_id;
	QString m_name;
	double m_x = 0.0;
	double m_y = 0.0;
	double m_rotation = 0.0;
};

#endif // LAYOUTITEM_H
