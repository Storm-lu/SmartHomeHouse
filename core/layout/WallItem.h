#ifndef WALLITEM_H
#define WALLITEM_H

#include "LayoutItem.h"

// Represents a straight wall segment defined by start (x, y) and end (endX, endY)
// in meters, plus thickness and height.
class WallItem : public LayoutItem
{
public:
	explicit WallItem(
		const QString& id = QString(),
		double startX = 0.0,
		double startY = 0.0,
		double endX = 0.0,
		double endY = 0.0,
		double thickness = LayoutDefaults::kDefaultWallThickness,
		double height = LayoutDefaults::kDefaultWallHeight
	);

	double endX() const;
	double endY() const;
	void setEnd(double endX, double endY);
	void setEndpoints(double startX, double startY, double endX, double endY);

	double thickness() const;
	void setThickness(double thickness);

	double height() const;
	void setHeight(double height);

	double length() const;
	double angleDegrees() const;
	bool isHorizontal(double tolerance = 1e-3) const;
	bool isVertical(double tolerance = 1e-3) const;

	WallProjection projectPoint(double px, double py) const;
	LayoutPoint pointAtOffset(double offset) const;
	bool sharesSameLine(const WallItem& other, double tolerance = 0.02) const;

	void translate(double dx, double dy) override;

	QString itemType() const override;
	std::unique_ptr<LayoutItem> clone() const override;
	QJsonObject toJson() const override;
	bool fromJson(const QJsonObject& obj, QString& error) override;
	LayoutRect boundingBox() const override;
	bool containsPoint(double px, double py, double tolerance = 0.18) const override;
	QVariantMap toVariantMap() const override;
	bool applyProperty(const QString& key, const QVariant& value, QString& error) override;

private:
	double m_endX = 0.0;
	double m_endY = 0.0;
	double m_thickness = LayoutDefaults::kDefaultWallThickness;
	double m_height = LayoutDefaults::kDefaultWallHeight;
};

#endif // WALLITEM_H
