#ifndef OPENINGITEM_H
#define OPENINGITEM_H

#include "LayoutItem.h"

// Represents a door or window hosted on a WallItem.
// `offset` is the distance from the parent wall's start point to the opening's near edge.
class OpeningItem : public LayoutItem
{
public:
	explicit OpeningItem(
		const QString& id = QString(),
		const QString& kind = QStringLiteral("door"),
		const QString& wallId = QString(),
		double offset = 0.0,
		double width = LayoutDefaults::kDefaultDoorWidth,
		double height = LayoutDefaults::kDefaultDoorHeight,
		double sill = 0.0
	);

	QString kind() const;          // "door" | "window"
	void setKind(const QString& kind);

	QString wallId() const;
	void setWallId(const QString& wallId);

	double offset() const;
	void setOffset(double offset);

	double width() const;
	void setWidth(double width);

	double height() const;
	void setHeight(double height);

	double sill() const;
	void setSill(double sill);

	double endOffset() const;
	bool isDoor() const;
	bool isWindow() const;

	QString itemType() const override;
	std::unique_ptr<LayoutItem> clone() const override;
	QJsonObject toJson() const override;
	bool fromJson(const QJsonObject& obj, QString& error) override;
	LayoutRect boundingBox() const override;
	bool containsPoint(double px, double py, double tolerance = 0.25) const override;
	QVariantMap toVariantMap() const override;
	bool applyProperty(const QString& key, const QVariant& value, QString& error) override;

private:
	QString m_kind = QStringLiteral("door");
	QString m_wallId;
	double m_offset = 0.0;
	double m_width = LayoutDefaults::kDefaultDoorWidth;
	double m_height = LayoutDefaults::kDefaultDoorHeight;
	double m_sill = 0.0;
};

#endif // OPENINGITEM_H
