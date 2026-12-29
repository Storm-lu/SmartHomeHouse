#ifndef LAYOUTTYPES_H
#define LAYOUTTYPES_H

#include <QList>
#include <QString>
#include <QStringList>
#include <QtGlobal>

#include <cmath>

struct LayoutPoint
{
	double x = 0.0;
	double y = 0.0;

	double distanceTo(const LayoutPoint& other) const
	{
		return std::hypot(other.x - x, other.y - y);
	}
};

struct LayoutRect
{
	double x = 0.0;
	double y = 0.0;
	double width = 0.0;
	double depth = 0.0;

	bool isValid() const { return width > 0.0 && depth > 0.0; }
	double left() const { return x; }
	double top() const { return y; }
	double right() const { return x + width; }
	double bottom() const { return y + depth; }
	double centerX() const { return x + width * 0.5; }
	double centerY() const { return y + depth * 0.5; }
	double area() const { return isValid() ? width * depth : 0.0; }

	bool contains(double px, double py, double tolerance = 1e-6) const
	{
		return px >= left() - tolerance && px <= right() + tolerance
			&& py >= top() - tolerance && py <= bottom() + tolerance;
	}

	bool intersects(const LayoutRect& other, double tolerance = 1e-6) const
	{
		if (!isValid() || !other.isValid())
			return false;
		return !(right() <= other.left() + tolerance
			|| left() >= other.right() - tolerance
			|| bottom() <= other.top() + tolerance
			|| top() >= other.bottom() - tolerance);
	}

	LayoutRect united(const LayoutRect& other) const
	{
		if (!isValid())
			return other;
		if (!other.isValid())
			return *this;
		const double minX = qMin(left(), other.left());
		const double minY = qMin(top(), other.top());
		const double maxX = qMax(right(), other.right());
		const double maxY = qMax(bottom(), other.bottom());
		return { minX, minY, maxX - minX, maxY - minY };
	}
};

struct WallProjection
{
	double offset = 0.0;     // Distance along wall from start point, clamped [0, length]
	double rawOffset = 0.0;  // Unclamped distance along wall
	double distance = 0.0;   // Perpendicular/Euclidean distance from point to wall segment
	double x = 0.0;
	double y = 0.0;
};

// Resolved world placement for a wall-mounted device. The position lies on the
// wall centerline, while the rotation keeps the device's local X axis parallel
// to the wall and its front (local +Z in the 3D view) facing into the room.
struct WallDevicePlacement
{
	bool valid = false;
	double x = 0.0;
	double y = 0.0;
	double rotation = 0.0;
	QString roomId;
	QString roomName;
};

struct WallSegment3D
{
	double startX = 0.0;
	double startY = 0.0;
	double endX = 0.0;
	double endY = 0.0;
	double bottom = 0.0;     // Meters from floor
	double top = 2.8;        // Meters from floor
	double thickness = 0.2;
	QString kind;            // "wall" | "door" | "window"
	QString openingId;
};

struct ValidationIssue
{
	enum class Severity
	{
		Error,
		Warning
	};

	Severity severity = Severity::Error;
	QString itemId;
	QString itemType;
	QString message;
};

struct HouseSummary
{
	QString id;
	QString name;
	QString filePath;
	QString updatedAt;
	int roomCount = 0;
	int deviceCount = 0;
	bool valid = true;
	QString errorMessage;
};

namespace LayoutDefaults
{
	inline constexpr int kSchemaVersion = 1;
	inline constexpr double kDefaultWallThickness = 0.2;
	inline constexpr double kDefaultWallHeight = 2.8;
	inline constexpr double kDefaultDoorWidth = 0.9;
	inline constexpr double kDefaultDoorHeight = 2.1;
	inline constexpr double kDefaultWindowWidth = 1.5;
	inline constexpr double kDefaultWindowHeight = 1.2;
	inline constexpr double kDefaultWindowSill = 0.9;
	inline constexpr double kGridSnap = 0.1;

	inline double snapToGrid(double value, double step = kGridSnap)
	{
		if (step <= 0.0)
			return value;
		return std::round(value / step) * step;
	}

	inline QStringList supportedRoomTypes()
	{
		return {
			QStringLiteral("living"),
			QStringLiteral("bedroom"),
			QStringLiteral("kitchen"),
			QStringLiteral("bathroom"),
			QStringLiteral("study"),
			QStringLiteral("balcony")
		};
	}

	inline QString roomTypeDisplayName(const QString& type)
	{
		if (type == QStringLiteral("living"))
			return QStringLiteral("客厅");
		if (type == QStringLiteral("bedroom"))
			return QStringLiteral("卧室");
		if (type == QStringLiteral("kitchen"))
			return QStringLiteral("厨房");
		if (type == QStringLiteral("bathroom"))
			return QStringLiteral("卫生间");
		if (type == QStringLiteral("study"))
			return QStringLiteral("书房");
		if (type == QStringLiteral("balcony"))
			return QStringLiteral("阳台");
		return QStringLiteral("房间");
	}

	inline QString defaultFloorColorForRoomType(const QString& type)
	{
		if (type == QStringLiteral("living"))
			return QStringLiteral("#c59f74");
		if (type == QStringLiteral("bedroom"))
			return QStringLiteral("#b8926a");
		if (type == QStringLiteral("kitchen"))
			return QStringLiteral("#d8d2c6");
		if (type == QStringLiteral("bathroom"))
			return QStringLiteral("#cfd6d8");
		if (type == QStringLiteral("study"))
			return QStringLiteral("#9e7b56");
		if (type == QStringLiteral("balcony"))
			return QStringLiteral("#c9b9a2");
		return QStringLiteral("#c59f74");
	}
}

#endif // LAYOUTTYPES_H
