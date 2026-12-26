#include "MeteorShowerItem.h"
#include "SkySettings.h"
#include "SnowfallItem.h"

#include <QDate>
#include <QSettings>
#include <QSignalSpy>
#include <QSGGeometry>
#include <QTemporaryDir>
#include <QtTest>

#include <cmath>
#include <memory>

namespace {
class InspectableMeteorShower : public MeteorShowerItem
{
public:
	using MeteorShowerItem::drawEffect;
	using MeteorShowerItem::vertexCapacity;
};

class InspectableSnowfall : public SnowfallItem
{
public:
	using SnowfallItem::drawEffect;
	using SnowfallItem::vertexCapacity;
};
}

class TestSky : public QObject
{
	Q_OBJECT

private slots:
	void settingsDefaultsAndPersistence();
	void fadeInAndOut();
	void pausedStopsSimulation();
	void seededSimulationRespectsCadenceAndCap();
	void rendersWarmStreakInsideBounds();
	void snowfallSettingDefaultsAndPersistence();
	void snowfallCountScalesWithAreaAndCaps();
	void snowfallFallsInLayeredRangesAndSways();
	void snowfallFollowsPointerAndSettles();
	void snowfallRendersSoftRoundFlakes();
};

void TestSky::settingsDefaultsAndPersistence()
{
	QTemporaryDir directory;
	QVERIFY2(directory.isValid(), qPrintable(directory.errorString()));
	const QString filePath = directory.filePath(QStringLiteral("sky-settings.ini"));

	{
		auto settings = std::make_unique<QSettings>(filePath, QSettings::IniFormat);
		SkySettings sky(std::move(settings));
		QCOMPARE(sky.meteorShowerEnabled(), true);
		QSignalSpy changed(&sky, &SkySettings::meteorShowerEnabledChanged);

		sky.setMeteorShowerEnabled(true);
		QCOMPARE(changed.count(), 0);
		sky.setMeteorShowerEnabled(false);
		QCOMPARE(sky.meteorShowerEnabled(), false);
		QCOMPARE(changed.count(), 1);
		sky.setMeteorShowerEnabled(false);
		QCOMPARE(changed.count(), 1);
	}

	{
		auto settings = std::make_unique<QSettings>(filePath, QSettings::IniFormat);
		QCOMPARE(settings->value(QStringLiteral("effects/meteorShowerEnabled")).toBool(), false);
		SkySettings sky(std::move(settings));
		QCOMPARE(sky.meteorShowerEnabled(), false);
		sky.setMeteorShowerEnabled(true);
	}

	{
		auto settings = std::make_unique<QSettings>(filePath, QSettings::IniFormat);
		SkySettings sky(std::move(settings));
		QCOMPARE(sky.meteorShowerEnabled(), true);
	}

	{
		auto settings = std::make_unique<QSettings>(filePath, QSettings::IniFormat);
		SkySettings sky(std::move(settings));
		QCOMPARE(sky.meteorShowerEnabled(), true);
		QVERIFY2(sky.meteorShowerEnabled(), "the default remains enabled on a fresh profile");
	}
}

void TestSky::fadeInAndOut()
{
	MeteorShowerItem item;
	item.setWidth(1600);
	item.setHeight(900);
	QCOMPARE(item.fadeDuration(), 600);
	QVERIFY(qAbs(item.effectOpacity()) < 1e-9);
	QCOMPARE(item.meteorCount(), 0);

	item.setFadeDuration(200);
	item.setActive(true);
	QVERIFY(qAbs(item.effectOpacity()) < 1e-9);
	item.advance(0.1);
	QVERIFY(qAbs(item.effectOpacity() - 0.5) < 0.01);
	item.advance(0.1);
	QVERIFY(qAbs(item.effectOpacity() - 1.0) < 0.001);

	for (int i = 0; i < 100 && item.meteorCount() == 0; ++i)
		item.advance(0.05);
	QCOMPARE(item.meteorCount(), 1);

	item.setActive(false);
	item.advance(0.1);
	QVERIFY(qAbs(item.effectOpacity() - 0.5) < 0.01);
	QCOMPARE(item.meteorCount(), 1); // existing streaks finish during the fade
	item.advance(0.1);
	QVERIFY(qAbs(item.effectOpacity()) < 1e-9);
	QCOMPARE(item.meteorCount(), 0);
}

void TestSky::pausedStopsSimulation()
{
	MeteorShowerItem item;
	item.setWidth(1600);
	item.setHeight(900);
	item.setFadeDuration(0);
	item.setRandomSeed(12345);
	item.setActive(true);
	QVERIFY(qAbs(item.effectOpacity() - 1.0) < 1e-9);

	item.advance(1.0);
	QCOMPARE(item.meteorCount(), 0); // the first arrival is never earlier than 1.6 s
	item.setPaused(true);
	item.advance(5.0);
	QCOMPARE(item.meteorCount(), 0);
	item.setPaused(false);
	item.advance(2.5);
	QCOMPARE(item.meteorCount(), 1);

	item.setActive(false);
	QCOMPARE(item.meteorCount(), 0);
}

void TestSky::seededSimulationRespectsCadenceAndCap()
{
	MeteorShowerItem item;
	item.setWidth(1600);
	item.setHeight(900);
	item.setFadeDuration(0);
	item.setRandomSeed(0xC0FFEEu);
	item.setActive(true);
	QSignalSpy countChanges(&item, &MeteorShowerItem::meteorCountChanged);

	constexpr qreal dt = 0.02;
	constexpr int steps = 12000; // 240 simulated seconds
	qreal time = 0.0;
	qreal lastSpawn = -1.0;
	int spawns = 0;
	int regularIntervals = 0;
	int burstGaps = 0;
	int maxSeen = 0;
	bool sawThree = false;
	bool sawArrivalAfterOneAndHalfSeconds = false;

	for (int step = 0; step < steps; ++step) {
		const int before = item.meteorCount();
		item.advance(dt);
		time += dt;
		const int after = item.meteorCount();
		QVERIFY2(after <= 3, "never more than three meteors on screen");
		QVERIFY(after >= 0);
		if (after > before) {
			QCOMPARE(after - before, 1);
			++spawns;
			if (lastSpawn < 0.0) {
				sawArrivalAfterOneAndHalfSeconds = time >= 1.5;
				QVERIFY2(time <= 3.2, "the first meteor arrives within a few seconds");
			} else {
				const qreal gap = time - lastSpawn;
				if (gap < 0.5) {
					// Consecutive burst members are released just fractions of a
					// second apart so all three share the sky for a moment.
					QVERIFY2(gap >= 0.07 && gap <= 0.22, qPrintable(QStringLiteral("burst gap %1").arg(gap)));
					++burstGaps;
				} else {
					QVERIFY2(gap >= 1.95 && gap <= 6.15, qPrintable(QStringLiteral("regular gap %1").arg(gap)));
					++regularIntervals;
				}
			}
			lastSpawn = time;
		}
		maxSeen = qMax(maxSeen, after);
		if (after == 3)
			sawThree = true;
	}

	QVERIFY(sawArrivalAfterOneAndHalfSeconds);
	QVERIFY2(regularIntervals > 20, qPrintable(QStringLiteral("regular intervals %1").arg(regularIntervals)));
	QVERIFY2(burstGaps >= 4, qPrintable(QStringLiteral("burst gaps %1").arg(burstGaps)));
	QVERIFY2(spawns >= 40 && spawns <= 150, qPrintable(QStringLiteral("total spawns %1").arg(spawns)));
	QCOMPARE(maxSeen, 3);
	QVERIFY2(sawThree, "an occasional burst puts three meteors on screen together");
	QVERIFY(countChanges.count() > 0);
	QVERIFY2(qAbs(item.effectOpacity() - 1.0) < 1e-9, "manual stepping never touches the master fade");
}

void TestSky::rendersWarmStreakInsideBounds()
{
	InspectableMeteorShower item;
	item.setWidth(1600);
	item.setHeight(900);
	item.setFadeDuration(0);
	item.setRandomSeed(42);
	item.setActive(true);
	QVERIFY(qAbs(item.effectOpacity() - 1.0) < 1e-9);

	for (int i = 0; i < 500 && item.meteorCount() == 0; ++i)
		item.advance(0.01);
	QCOMPARE(item.meteorCount(), 1);
	item.advance(0.12); // well inside the fade-in window of the streak
	QCOMPARE(item.meteorCount(), 1);

	const int capacity = item.vertexCapacity();
	QCOMPARE(capacity, 108);
	QSGGeometry geometry(QSGGeometry::defaultAttributes_ColoredPoint2D(), capacity);
	item.drawEffect(geometry, item.effectOpacity());
	QSGGeometry::ColoredPoint2D* vertices = geometry.vertexDataAsColoredPoint2D();
	QVERIFY(vertices != nullptr);

	int lit = 0;
	int largestAlpha = 0;
	QList<QPair<float, float>> litPositions;
	float minX = 1.0e9f;
	float maxX = -1.0e9f;
	float minY = 1.0e9f;
	float maxY = -1.0e9f;
	for (int i = 0; i < geometry.vertexCount(); ++i) {
		const QSGGeometry::ColoredPoint2D& vertex = vertices[i];
		if (vertex.a == 0)
			continue;
		++lit;
		const QPair<float, float> position(vertex.x, vertex.y);
		if (!litPositions.contains(position))
			litPositions.append(position);
		largestAlpha = qMax(largestAlpha, static_cast<int>(vertex.a));
		minX = qMin(minX, vertex.x);
		maxX = qMax(maxX, vertex.x);
		minY = qMin(minY, vertex.y);
		maxY = qMax(maxY, vertex.y);
		QVERIFY2(vertex.r == vertex.a, "vertex colours are premultiplied");
		QVERIFY(vertex.g <= vertex.a && vertex.b <= vertex.a);
		QVERIFY(vertex.r >= vertex.b); // warm white
	}
	// The centre column is emitted once per touching triangle: 15 non-zero
	// vertices, but only three distinct positions along the streak.
	QCOMPARE(lit, 15);
	QCOMPARE(litPositions.size(), 3);
	QVERIFY2(largestAlpha > 20 && largestAlpha <= 190, qPrintable(QStringLiteral("largest alpha %1").arg(largestAlpha)));
	QVERIFY2(minX >= 0.0f && maxX <= 1600.0f && minY >= 0.0f && maxY <= 900.0f,
		qPrintable(QStringLiteral("streak bounds %1,%2 .. %3,%4").arg(minX).arg(minY).arg(maxX).arg(maxY)));
	QVERIFY(maxX - minX > 4.0f);
	QVERIFY(maxY - minY > 4.0f);

	item.setActive(false); // zero-duration fade: immediate reset for the next night
	QCOMPARE(item.meteorCount(), 0);
	item.drawEffect(geometry, item.effectOpacity());
	vertices = geometry.vertexDataAsColoredPoint2D();
	for (int i = 0; i < geometry.vertexCount(); ++i)
		QCOMPARE(static_cast<int>(vertices[i].a), 0);
}

void TestSky::snowfallSettingDefaultsAndPersistence()
{
	for (int month = 1; month <= 12; ++month) {
		const bool expectedWinter = month == 12 || month == 1 || month == 2;
		QCOMPARE(SkySettings::isWinterMonth(month), expectedWinter);
	}

	const bool expectedDefault = SkySettings::isWinterMonth(QDate::currentDate().month());
	QTemporaryDir directory;
	QVERIFY2(directory.isValid(), qPrintable(directory.errorString()));
	const QString filePath = directory.filePath(QStringLiteral("sky-settings.ini"));

	{
		auto settings = std::make_unique<QSettings>(filePath, QSettings::IniFormat);
		SkySettings sky(std::move(settings));
		QCOMPARE(sky.snowfallEnabled(), expectedDefault);
		QCOMPARE(sky.meteorShowerEnabled(), true); // unrelated default is unchanged
		QSignalSpy changed(&sky, &SkySettings::snowfallEnabledChanged);

		sky.setSnowfallEnabled(expectedDefault);
		QCOMPARE(changed.count(), 0);
		sky.setSnowfallEnabled(!expectedDefault);
		QCOMPARE(sky.snowfallEnabled(), !expectedDefault);
		QCOMPARE(changed.count(), 1);
		sky.setSnowfallEnabled(!expectedDefault);
		QCOMPARE(changed.count(), 1);
		QCOMPARE(sky.meteorShowerEnabled(), true);
	}

	{
		auto settings = std::make_unique<QSettings>(filePath, QSettings::IniFormat);
		QCOMPARE(settings->value(QStringLiteral("effects/snowfallEnabled")).toBool(), !expectedDefault);
		SkySettings sky(std::move(settings));
		QCOMPARE(sky.snowfallEnabled(), !expectedDefault);
		// An existing Task 1 profile that only contains the meteor preference
		// must still receive the new seasonal default.
		settings = std::make_unique<QSettings>(filePath, QSettings::IniFormat);
		settings->remove(QStringLiteral("effects/snowfallEnabled"));
		settings->setValue(QStringLiteral("effects/meteorShowerEnabled"), false);
		settings->sync();
		SkySettings migrated(std::move(settings));
		QCOMPARE(migrated.meteorShowerEnabled(), false);
		QCOMPARE(migrated.snowfallEnabled(), expectedDefault);
		QSignalSpy changed(&migrated, &SkySettings::snowfallEnabledChanged);
		migrated.setSnowfallEnabled(!expectedDefault);
		QCOMPARE(changed.count(), 1);
		QCOMPARE(migrated.meteorShowerEnabled(), false);
	}
}

void TestSky::snowfallCountScalesWithAreaAndCaps()
{
	SnowfallItem item;
	item.setWidth(1920);
	item.setHeight(1080);
	item.setFadeDuration(0);
	item.setRandomSeed(7);
	item.setActive(true);
	item.advance(0.01);
	QCOMPARE(item.flakeCount(), 200);

	item.setWidth(1280);
	item.setHeight(720);
	QCOMPARE(item.flakeCount(), 89);

	item.setWidth(960);
	item.setHeight(600);
	QCOMPARE(item.flakeCount(), 56);

	item.setWidth(3840);
	item.setHeight(2160);
	QCOMPARE(item.flakeCount(), 300); // area keeps growing, count is capped

	item.setWidth(2560);
	item.setHeight(1440);
	QCOMPARE(item.flakeCount(), 300);

	item.setActive(false);
	QCOMPARE(item.flakeCount(), 0);
	item.setActive(true);
	item.advance(0.01);
	QCOMPARE(item.flakeCount(), 300);
}

void TestSky::snowfallFallsInLayeredRangesAndSways()
{
	SnowfallItem item;
	item.setWidth(1920);
	item.setHeight(1080);
	item.setFadeDuration(0);
	item.setRandomSeed(0x51A7u);
	item.setActive(true);
	QSignalSpy countChanges(&item, &SnowfallItem::flakeCountChanged);
	item.advance(1.0 / 60.0);
	QCOMPARE(item.flakeCount(), 200);
	QCOMPARE(countChanges.count(), 1);

	int layerCounts[3] = { 0, 0, 0 };
	for (int i = 0; i < item.m_count; ++i) {
		const SnowfallItem::Flake& flake = item.m_flakes[static_cast<size_t>(i)];
		QVERIFY2(flake.layer >= 0 && flake.layer <= 2, "every flake belongs to one of three depth layers");
		++layerCounts[flake.layer];
		QVERIFY(flake.radius >= 1.0 && flake.radius <= 3.0);
		QVERIFY(flake.alpha >= 0.35 && flake.alpha <= 0.85);
		QVERIFY(flake.fallSpeed >= 20.0 && flake.fallSpeed <= 70.0);
		if (flake.layer == 0) {
			QVERIFY(flake.radius <= 1.55);
			QVERIFY(flake.alpha <= 0.50);
			QVERIFY(flake.fallSpeed <= 34.0);
		} else if (flake.layer == 1) {
			QVERIFY(flake.radius >= 1.60 && flake.radius <= 2.25);
			QVERIFY(flake.alpha >= 0.50 && flake.alpha <= 0.67);
			QVERIFY(flake.fallSpeed >= 34.0 && flake.fallSpeed <= 52.0);
		} else {
			QVERIFY(flake.radius >= 2.30);
			QVERIFY(flake.alpha >= 0.68);
			QVERIFY(flake.fallSpeed >= 52.0);
		}
	}
	QCOMPARE(layerCounts[0], 100);
	QCOMPARE(layerCounts[1], 60);
	QCOMPARE(layerCounts[2], 40);

	QVector<qreal> startX(item.m_count);
	QVector<qreal> startY(item.m_count);
	QVector<qreal> fallSpeeds(item.m_count);
	for (int i = 0; i < item.m_count; ++i) {
		startX[i] = item.m_flakes[static_cast<size_t>(i)].x;
		startY[i] = item.m_flakes[static_cast<size_t>(i)].y;
		fallSpeeds[i] = item.m_flakes[static_cast<size_t>(i)].fallSpeed;
	}
	for (int step = 0; step < 60; ++step)
		item.advance(1.0 / 60.0); // one second of normal fall, no pointer input

	int falling = 0;
	int swaying = 0;
	for (int i = 0; i < item.m_count; ++i) {
		const SnowfallItem::Flake& flake = item.m_flakes[static_cast<size_t>(i)];
		const qreal dy = flake.y - startY[i];
		if (dy > 0.0) {
			QVERIFY2(qAbs(dy - fallSpeeds[i]) < 0.05,
				qPrintable(QStringLiteral("flake fell %1 px, expected %2").arg(dy).arg(fallSpeeds[i])));
			++falling;
		}
		qreal dx = flake.x - startX[i];
		if (dx > 960.0)
			dx -= 1920.0;
		else if (dx < -960.0)
			dx += 1920.0;
		if (qAbs(dx) > 1.0)
			++swaying;
		QVERIFY(qAbs(flake.vx) < 1.0e-9); // no breeze without pointer input
	}
	QVERIFY(falling > 120); // the rest wrapped from the bottom back to the top
	QVERIFY(swaying > 60);
	QCOMPARE(countChanges.count(), 1); // normal falling never changes the population
}

void TestSky::snowfallFollowsPointerAndSettles()
{
	SnowfallItem item;
	item.setWidth(1920);
	item.setHeight(1080);
	item.setFadeDuration(0);
	item.setRandomSeed(0xBEEFu);
	item.setActive(true);
	item.advance(1.0 / 60.0);
	QCOMPARE(item.flakeCount(), 200);

	// Pointer samples are velocity-limited and cleared when hover ends.
	item.pointerMoved(300.0, 300.0);
	QVERIFY(item.m_pointerActive);
	QVERIFY(qAbs(item.m_pointerVelocity.x()) < 1.0e-9);
	item.applyPointerSample(400.0, 300.0, 0.05); // raw 2000 px/s, capped at 900
	QVERIFY(qAbs(item.m_pointerVelocity.x() - SnowfallItem::kMaxPointerSpeed) < 0.01);
	item.clearPointer();
	QVERIFY(!item.m_pointerActive);
	QVERIFY(qAbs(item.m_pointerVelocity.x()) < 1.0e-9);

	int anchor = -1;
	for (int i = 0; i < item.m_count; ++i) {
		const SnowfallItem::Flake& candidate = item.m_flakes[static_cast<size_t>(i)];
		if (candidate.x > 400.0 && candidate.x < 1300.0 && candidate.y > 200.0 && candidate.y < 700.0) {
			anchor = i;
			break;
		}
	}
	QVERIFY2(anchor >= 0, "seeded population contains a central anchor flake");
	const qreal pointerX = item.m_flakes[static_cast<size_t>(anchor)].x;
	const qreal pointerY = item.m_flakes[static_cast<size_t>(anchor)].y;
	int middle = -1;
	int distant = -1;
	for (int i = 0; i < item.m_count; ++i) {
		if (i == anchor)
			continue;
		const SnowfallItem::Flake& candidate = item.m_flakes[static_cast<size_t>(i)];
		const qreal d = std::hypot(candidate.x - pointerX, candidate.y - pointerY);
		if (middle < 0 && d >= 70.0 && d <= 120.0)
			middle = i;
		if (distant < 0 && d > 180.0)
			distant = i;
	}
	QVERIFY2(middle >= 0, "found a flake in the outer half of the hand's breeze");
	QVERIFY2(distant >= 0, "found a flake unaffected by the hand");

	item.m_pointerActive = true;
	item.m_pointerX = pointerX;
	item.m_pointerY = pointerY;
	item.m_pointerVelocity = QPointF(600.0, 0.0);
	item.advance(1.0 / 60.0);

	const SnowfallItem::Flake& nearFlake = item.m_flakes[static_cast<size_t>(anchor)];
	const SnowfallItem::Flake& middleFlake = item.m_flakes[static_cast<size_t>(middle)];
	const SnowfallItem::Flake& distantFlake = item.m_flakes[static_cast<size_t>(distant)];
	QVERIFY2(nearFlake.vx > 20.0, qPrintable(QStringLiteral("near flake picked up %1 px/s").arg(nearFlake.vx)));
	QVERIFY2(middleFlake.vx > 0.0, "a flake 70-120 px away still feels a hint of the sweep");
	QVERIFY2(nearFlake.vx > middleFlake.vx * 5.0, "the breeze is strongest closest to the pointer");
	QVERIFY2(qAbs(distantFlake.vx) < 1.0e-9, "a flake outside the 130 px radius is untouched");

	// Keep the pointer travelling with the anchor for twenty frames: the flake
	// follows its motion instead of being pushed away or pulled toward it.
	for (int step = 0; step < 20; ++step) {
		const SnowfallItem::Flake& moving = item.m_flakes[static_cast<size_t>(anchor)];
		item.m_pointerX = moving.x;
		item.m_pointerY = moving.y;
		item.m_pointerVelocity = QPointF(600.0, 0.0);
		item.m_pointerActive = true;
		item.advance(1.0 / 60.0);
	}
	const qreal peakVx = item.m_flakes[static_cast<size_t>(anchor)].vx;
	QVERIFY2(peakVx > 300.0, qPrintable(QStringLiteral("anchor followed sweep at %1 px/s").arg(peakVx)));

	item.clearPointer(); // pointer leaves the window
	for (int step = 0; step < 60; ++step)
		item.advance(1.0 / 60.0);
	const SnowfallItem::Flake& settled = item.m_flakes[static_cast<size_t>(anchor)];
	QVERIFY2(qAbs(settled.vx) < peakVx * 0.22,
		qPrintable(QStringLiteral("residual drift %1 px/s after one second (peak %2)").arg(settled.vx).arg(peakVx)));
	QVERIFY2(qAbs(settled.vy - settled.fallSpeed) < settled.fallSpeed * 0.25,
		qPrintable(QStringLiteral("vertical velocity %1 returned toward %2").arg(settled.vy).arg(settled.fallSpeed)));
	for (int i = 0; i < item.m_count; ++i)
		QVERIFY(qAbs(item.m_flakes[static_cast<size_t>(i)].vx) < peakVx * 0.25);
}

void TestSky::snowfallRendersSoftRoundFlakes()
{
	InspectableSnowfall item;
	item.setWidth(1920);
	item.setHeight(1080);
	item.setFadeDuration(0);
	item.setRandomSeed(99);
	item.setActive(true);
	item.advance(1.0 / 60.0);
	QVERIFY(qAbs(item.effectOpacity() - 1.0) < 1.0e-9);

	const int capacity = item.vertexCapacity();
	QCOMPARE(capacity, SnowfallItem::kMaxFlakes * SnowfallItem::kSegments * 3);
	QSGGeometry geometry(QSGGeometry::defaultAttributes_ColoredPoint2D(), capacity);
	item.drawEffect(geometry, item.effectOpacity());
	QSGGeometry::ColoredPoint2D* vertices = geometry.vertexDataAsColoredPoint2D();
	QVERIFY(vertices != nullptr);
	QVERIFY(vertices[0].a > 0);
	QCOMPARE(static_cast<int>(vertices[1].a), 0);
	QCOMPARE(static_cast<int>(vertices[2].a), 0);

	int lit = 0;
	int transparent = 0;
	int minimumAlpha = 255;
	int maximumAlpha = 0;
	for (int i = 0; i < geometry.vertexCount(); ++i) {
		const QSGGeometry::ColoredPoint2D& vertex = vertices[i];
		if (vertex.a == 0) {
			++transparent;
			continue;
		}
		++lit;
		minimumAlpha = qMin(minimumAlpha, static_cast<int>(vertex.a));
		maximumAlpha = qMax(maximumAlpha, static_cast<int>(vertex.a));
		QVERIFY2(vertex.r <= vertex.a && vertex.g <= vertex.a && vertex.b <= vertex.a,
			"vertex colours are premultiplied");
		QVERIFY(vertex.g >= vertex.r); // icy, almost-white highlight
		QCOMPARE(static_cast<int>(vertex.b), static_cast<int>(vertex.a));
	}
	QCOMPARE(lit, item.flakeCount() * SnowfallItem::kSegments);
	QCOMPARE(lit + transparent, capacity);
	QVERIFY(minimumAlpha >= 89 && maximumAlpha <= 218);
	QVERIFY(maximumAlpha >= 210);

	const float dx = vertices[1].x - vertices[0].x;
	const float dy = vertices[1].y - vertices[0].y;
	const qreal radius = item.m_flakes[0].radius;
	QVERIFY(qAbs(std::hypot(dx, dy) - radius) < 0.01);

	item.setActive(false); // zero-duration fade: immediately quiet
	QCOMPARE(item.flakeCount(), 0);
	item.drawEffect(geometry, item.effectOpacity());
	vertices = geometry.vertexDataAsColoredPoint2D();
	for (int i = 0; i < geometry.vertexCount(); ++i)
		QCOMPARE(static_cast<int>(vertices[i].a), 0);
}

QTEST_MAIN(TestSky)
#include "tst_sky.moc"
