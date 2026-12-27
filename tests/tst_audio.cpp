#include "SoundManager.h"

#include <QCoreApplication>
#include <QDirIterator>
#include <QFile>
#include <QSettings>
#include <QSignalSpy>
#include <QTemporaryDir>
#include <QtTest>

#include <algorithm>
#include <cmath>
#include <cstdint>
#include <memory>

namespace
{
quint32 readLe32(const QByteArray& bytes, qsizetype offset)
{
    const auto* p = reinterpret_cast<const unsigned char*>(bytes.constData() + offset);
    return quint32(p[0]) | (quint32(p[1]) << 8) | (quint32(p[2]) << 16) | (quint32(p[3]) << 24);
}

quint16 readLe16(const QByteArray& bytes, qsizetype offset)
{
    const auto* p = reinterpret_cast<const unsigned char*>(bytes.constData() + offset);
    return quint16(p[0]) | (quint16(p[1]) << 8);
}
}

class TestAudio : public QObject
{
    Q_OBJECT

private slots:
    void initTestCase();
    void cleanupTestCase();
    void embeddedWavCatalogIsComplete();
    void embeddedWavFilesArePcm16WithSafeLevels();
    void volumeAndMutePersistence();
    void publicApiDegradesSafelyWithoutAudio();

private:
    std::unique_ptr<QTemporaryDir> m_settingsDir;
};

void TestAudio::initTestCase()
{
    m_settingsDir = std::make_unique<QTemporaryDir>();
    QVERIFY2(m_settingsDir->isValid(), qPrintable(m_settingsDir->errorString()));
    // Redirect SoundManager's default QSettings into a throw-away INI profile so
    // tests never read or overwrite the user's real volume/mute preferences.
    QCoreApplication::setOrganizationName(QStringLiteral("SmartHomeHouseAudioTests"));
    QCoreApplication::setApplicationName(QStringLiteral("tst_audio"));
    QSettings::setDefaultFormat(QSettings::IniFormat);
    QSettings::setPath(QSettings::IniFormat, QSettings::UserScope, m_settingsDir->path());
}

void TestAudio::cleanupTestCase()
{
    m_settingsDir.reset();
}

void TestAudio::embeddedWavCatalogIsComplete()
{
    QStringList paths;
    QDirIterator it(QStringLiteral(":/sounds"), QStringList{QStringLiteral("*.wav")}, QDir::Files,
        QDirIterator::Subdirectories);
    while (it.hasNext())
        paths.append(it.next());
    paths.sort();
    QCOMPARE(paths.size(), 28);
    QCOMPARE(paths.filter(QStringLiteral("/ui/")).size(), 14);
    QCOMPARE(paths.filter(QStringLiteral("/device/")).size(), 10);
    QCOMPARE(paths.filter(QStringLiteral("/scene/")).size(), 4);
}

void TestAudio::embeddedWavFilesArePcm16WithSafeLevels()
{
    int checked = 0;
    QDirIterator it(QStringLiteral(":/sounds"), QStringList{QStringLiteral("*.wav")}, QDir::Files,
        QDirIterator::Subdirectories);
    while (it.hasNext()) {
        const QString path = it.next();
        QFile file(path);
        QVERIFY2(file.open(QIODevice::ReadOnly), qPrintable(path));
        const QByteArray bytes = file.readAll();
        QVERIFY2(bytes.size() > 44, qPrintable(path));
        QVERIFY2(bytes.left(4) == "RIFF" && bytes.mid(8, 4) == "WAVE", qPrintable(path));

        bool hasFormat = false;
        bool hasData = false;
        quint16 format = 0;
        quint16 channels = 0;
        quint32 sampleRate = 0;
        quint16 bits = 0;
        qsizetype dataOffset = -1;
        qsizetype dataSize = 0;

        qsizetype offset = 12;
        while (offset + 8 <= bytes.size()) {
            const QByteArray id = bytes.mid(offset, 4);
            const quint32 size = readLe32(bytes, offset + 4);
            const qsizetype payload = offset + 8;
            QVERIFY2(payload + qsizetype(size) <= bytes.size(), qPrintable(path));
            if (id == "fmt ") {
                QVERIFY2(size >= 16, qPrintable(path));
                format = readLe16(bytes, payload);
                channels = readLe16(bytes, payload + 2);
                sampleRate = readLe32(bytes, payload + 4);
                bits = readLe16(bytes, payload + 14);
                hasFormat = true;
            } else if (id == "data") {
                dataOffset = payload;
                dataSize = qsizetype(size);
                hasData = true;
            }
            offset = payload + qsizetype(size) + (size & 1u);
        }
        QVERIFY2(hasFormat && hasData, qPrintable(path));
        QVERIFY2(format == 1 && bits == 16 && sampleRate == 44100, qPrintable(path));
        QVERIFY2(channels == 1 || channels == 2, qPrintable(path));
        QVERIFY2(dataOffset >= 0 && dataSize > 0, qPrintable(path));
        QVERIFY2(dataSize % (2 * channels) == 0, qPrintable(path));

        const qreal durationSeconds = qreal(dataSize) / (44100.0 * channels * 2.0);
        QVERIFY2(durationSeconds >= 0.004 && durationSeconds <= 4.0,
            qPrintable(QStringLiteral("%1: %2 s").arg(path).arg(durationSeconds)));

        qint16 peak = 0;
        for (qsizetype i = 0; i + 1 < dataSize; i += 2) {
            const qint16 sample = qint16(readLe16(bytes, dataOffset + i));
            peak = std::max(peak, qint16(std::abs(qint32(sample)) > 32767 ? 32767 : std::abs(qint32(sample))));
        }
        const qreal peakLinear = qreal(peak) / 32768.0;
        QVERIFY2(peakLinear > 0.02 && peakLinear <= 0.60, qPrintable(path));
        ++checked;
    }
    QCOMPARE(checked, 28);
}

void TestAudio::volumeAndMutePersistence()
{
    {
        SoundManager sound;
        QSignalSpy volumeSpy(&sound, &SoundManager::volumeChanged);
        QSignalSpy mutedSpy(&sound, &SoundManager::mutedChanged);
        QCOMPARE(sound.volume(), 0.80);
        QCOMPARE(sound.isMuted(), false);

        sound.setVolume(0.48);
        QCOMPARE(sound.volume(), 0.48);
        QCOMPARE(volumeSpy.count(), 1);
        sound.setVolume(0.48);
        QCOMPARE(volumeSpy.count(), 1);

        sound.setMuted(true);
        QCOMPARE(sound.isMuted(), true);
        QCOMPARE(mutedSpy.count(), 1);
        sound.setMuted(true);
        QCOMPARE(mutedSpy.count(), 1);
    }
    {
        SoundManager restored;
        QCOMPARE(restored.volume(), 0.48);
        QCOMPARE(restored.isMuted(), true);
    }
}

void TestAudio::publicApiDegradesSafelyWithoutAudio()
{
    // Use the persisted muted state above so exercising the API never emits
    // sound through a developer or CI audio device.
    SoundManager sound;
    const QMetaEnum ids = QMetaEnum::fromType<SoundManager::SoundId>();
    for (int i = 0; i < ids.keyCount(); ++i) {
        const auto id = static_cast<SoundManager::SoundId>(ids.value(i));
        sound.play(id);
    }
    sound.startLoop(SoundManager::SoundId::AcFan, 300, 10);
    sound.startLoop(SoundManager::SoundId::CurtainMotor, 300);
    sound.syncLoopState(SoundManager::SoundId::AcFan, false);
    sound.syncLoopState(SoundManager::SoundId::CurtainMotor, false);
    sound.stopLoop(SoundManager::SoundId::AcFan);
    sound.stopLoop(SoundManager::SoundId::CurtainMotor);
    sound.setVolume(0.0);
    sound.setMuted(false);
    sound.setVolume(0.2);
    QTest::qWait(30);
    QCOMPARE(sound.isMuted(), false);
    QCOMPARE(sound.volume(), 0.2);
}

QTEST_GUILESS_MAIN(TestAudio)
#include "tst_audio.moc"
