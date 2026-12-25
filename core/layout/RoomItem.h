#ifndef ROOMITEM_H
#define ROOMITEM_H

#include "LayoutItem.h"

// Spatial room zone in a custom house layout (named RoomItem to avoid colliding
// with core/rooms/Room.h which manages runtime smart devices).
class RoomItem : public LayoutItem
{
public:
	explicit RoomItem(
		const QString& id = QString(),
		const QString& name = QString(),
		const QString& roomType = QStringLiteral("living"),
		double x = 0.0,
		double y = 0.0,
		double width = 4.0,
		double depth = 4.0,
		const QString& floorColor = QString()
	);

	QString roomType() const;
	void setRoomType(const QString& roomType);
	QString roomTypeDisplayName() const;

	double width() const;
	void setWidth(double width);

	double depth() const;
	void setDepth(double depth);

	QString floorColor() const;
	bool setFloorColor(const QString& color);

	LayoutRect rect() const;
	double area() const;

	QString itemType() const override;
	std::unique_ptr<LayoutItem> clone() const override;
	QJsonObject toJson() const override;
	bool fromJson(const QJsonObject& obj, QString& error) override;
	LayoutRect boundingBox() const override;
	bool containsPoint(double px, double py, double tolerance = 0.0) const override;
	QVariantMap toVariantMap() const override;
	bool applyProperty(const QString& key, const QVariant& value, QString& error) override;

private:
	QString m_roomType = QStringLiteral("living");
	double m_width = 4.0;
	double m_depth = 4.0;
	QString m_floorColor;
};

#endif // ROOMITEM_H
