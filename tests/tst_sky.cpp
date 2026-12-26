#include "MeteorShowerItem.h"
#include "SkySettings.h"

#include <QSettings>
#include <QSignalSpy>
#include <QSGGeometry>
#include <QTemporaryDir>
#include <QtTest>

#include <memory>

namespace {
class InspectableMeteorShower : public MeteorShowerItem
{
public:
	using MeteorShowerItem::drawEffect;
	using MeteorShowerItem::vertexCapacity;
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

QTEST_MAIN(TestSky)
#include "tst_sky.moc"
