#ifndef HOUSEDOCUMENT_H
#define HOUSEDOCUMENT_H

#include "LayoutItem.h"
#include "LayoutTypes.h"
#include "../scenes/Scene.h"

#include <QByteArray>
#include <QJsonObject>
#include <QList>
#include <QString>

#include <memory>
#include <vector>

class DevicePlacementItem;
class Home;
class OpeningItem;
class RoomItem;
class WallItem;

// Aggregate root representing a user-defined house: metadata, spatial layout
// items (rooms, walls, openings, device placements), and smart scenes.
class HouseDocument
{
public:
	explicit HouseDocument(
		const QString& id = QString(),
		const QString& name = QStringLiteral("我的新家")
	);

	HouseDocument(const HouseDocument& other);
	HouseDocument& operator=(const HouseDocument& other);
	HouseDocument(HouseDocument&&) noexcept = default;
	HouseDocument& operator=(HouseDocument&&) noexcept = default;
	~HouseDocument() = default;

	int schemaVersion() const;
	QString id() const;
	void setId(const QString& id);

	QString name() const;
	void setName(const QString& name);

	QString createdAt() const;
	void setCreatedAt(const QString& isoTimestamp);

	QString updatedAt() const;
	void setUpdatedAt(const QString& isoTimestamp);
	void touchUpdatedAt();

	const std::vector<std::unique_ptr<LayoutItem>>& items() const;
	int itemCount() const;

	void addItem(std::unique_ptr<LayoutItem> item);
	std::unique_ptr<LayoutItem> removeItem(const QString& id);
	LayoutItem* findItem(const QString& id);
	const LayoutItem* findItem(const QString& id) const;

	QList<RoomItem*> rooms();
	QList<const RoomItem*> rooms() const;
	QList<WallItem*> walls();
	QList<const WallItem*> walls() const;
	QList<OpeningItem*> openings();
	QList<const OpeningItem*> openings() const;
	QList<DevicePlacementItem*> devices();
	QList<const DevicePlacementItem*> devices() const;

	QList<const OpeningItem*> openingsOnWall(const QString& wallId) const;
	const RoomItem* findRoomAt(double x, double y) const;
	const RoomItem* findRoomByName(const QString& name) const;
	const WallItem* findNearestWall(double px, double py, double maxDistance, WallProjection* outProj = nullptr) const;
	const OpeningItem* findNearestOpening(double px, double py, const QString& kindFilter, double maxDistance) const;
	// Computes a wall-mounted device placement for the room on the pointer's
	// side of the wall. Centerline pointers and persisted geometry use the
	// supplied room/rotation preferences to keep their side stable.
	WallDevicePlacement resolveWallDevicePlacement(
		const WallItem& wall,
		double pointerX,
		double pointerY,
		const QString& preferredRoomId = QString(),
		double preferredRotation = 0.0,
		bool hasPreferredRotation = false
	) const;

	QList<Scene>& scenes();
	const QList<Scene>& scenes() const;
	void setScenes(const QList<Scene>& scenes);

	// Spatial helpers (used by both the 2D editor and 3D renderer).
	void refreshDerivedGeometry();
	LayoutRect bounds() const;
	QList<WallSegment3D> splitWallSegments(const WallItem& wall) const;

	// Generates missing wall segments for a rectangular room so adjacent rooms
	// share a single wall instead of creating duplicate overlapping walls.
	std::vector<std::unique_ptr<WallItem>> createNonOverlappingWallsForRoom(
		const RoomItem& room,
		double thickness = LayoutDefaults::kDefaultWallThickness,
		double height = LayoutDefaults::kDefaultWallHeight
	) const;

	// Bridges the layout document with the runtime OOP Home/Device model.
	std::unique_ptr<Home> buildRuntimeHome(QString* error = nullptr) const;
	void syncDeviceStatesFromHome(const Home& home);

	// Serialization (schemaVersion checked explicitly).
	QJsonObject toJsonObject() const;
	bool fromJsonObject(const QJsonObject& obj, QString& error);
	QByteArray serialize() const;
	bool deserialize(const QByteArray& bytes, QString& error);

	static std::unique_ptr<HouseDocument> createBlank(const QString& name = QStringLiteral("我的新家"));

private:
	int m_schemaVersion = LayoutDefaults::kSchemaVersion;
	QString m_id;
	QString m_name;
	QString m_createdAt;
	QString m_updatedAt;
	std::vector<std::unique_ptr<LayoutItem>> m_items;
	QList<Scene> m_scenes;
};

#endif // HOUSEDOCUMENT_H
