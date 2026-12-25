#ifndef DEVICEPLACEMENTITEM_H
#define DEVICEPLACEMENTITEM_H

#include "LayoutItem.h"

// Spatial placement and persisted state for one smart device in a HouseDocument.
// Reuses DeviceFactory for canonical device types and display names.
class DevicePlacementItem : public LayoutItem
{
public:
	explicit DevicePlacementItem(
		const QString& id = QString(),
		const QString& deviceType = QStringLiteral("Light"),
		const QString& name = QString(),
		const QString& roomId = QString(),
		double x = 0.0,
		double y = 0.0
	);

	QString deviceType() const;
	void setDeviceType(const QString& deviceType);

	QString roomId() const;
	void setRoomId(const QString& roomId);

	QString attachedToId() const;
	void setAttachedToId(const QString& attachedToId);

	bool powered() const;
	void setPowered(bool powered);

	const QVariantMap& properties() const;
	void setProperties(const QVariantMap& properties);
	void setPropertyValue(const QString& key, const QVariant& value);

	QString itemType() const override;
	std::unique_ptr<LayoutItem> clone() const override;
	QJsonObject toJson() const override;
	bool fromJson(const QJsonObject& obj, QString& error) override;
	LayoutRect boundingBox() const override;
	bool containsPoint(double px, double py, double tolerance = 0.35) const override;
	QVariantMap toVariantMap() const override;
	bool applyProperty(const QString& key, const QVariant& value, QString& error) override;

private:
	QString m_deviceType = QStringLiteral("Light");
	QString m_roomId;
	QString m_attachedToId;
	bool m_powered = false;
	QVariantMap m_properties;
};

#endif // DEVICEPLACEMENTITEM_H
