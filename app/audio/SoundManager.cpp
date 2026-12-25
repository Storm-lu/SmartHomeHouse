#include "SoundManager.h"
#include "SoundSynthesizer.h"

#include <QAudioDevice>
#include <QCoreApplication>
#include <QDebug>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QMediaDevices>
#include <QSettings>
#include <QSoundEffect>
#include <QStandardPaths>
#include <QUrl>

#if QT_VERSION >= QT_VERSION_CHECK(6, 7, 0)
#include <QtAudio>
#else
#include <QAudio>
#endif

#include <algorithm>
#include <array>

namespace
{
constexpr qint64 kSliderTickCooldownMs = 70;
constexpr qreal kDefaultVolume = 0.80;
constexpr auto kSettingsVolumeKey = "audio/volume";
constexpr auto kSettingsMutedKey = "audio/muted";
constexpr auto kVersionFileName = "sounds.version";

constexpr std::array<SoundManager::SoundId, 12> kAllSoundIds{
    SoundManager::SoundId::Click,
    SoundManager::SoundId::SwitchOn,
    SoundManager::SoundId::SwitchOff,
    SoundManager::SoundId::SliderTick,
    SoundManager::SoundId::DrawerOpen,
    SoundManager::SoundId::DrawerClose,
    SoundManager::SoundId::ViewSwitch,
    SoundManager::SoundId::SceneActivate,
    SoundManager::SoundId::Success,
    SoundManager::SoundId::Error,
    SoundManager::SoundId::Alarm,
    SoundManager::SoundId::Startup
};

int readCachedVersion(const QString& versionPath)
{
    QFile file(versionPath);
    if (!file.open(QIODevice::ReadOnly))
        return -1;
    bool ok = false;
    const int version = file.readAll().trimmed().toInt(&ok);
    return ok ? version : -1;
}

void writeCachedVersion(const QString& versionPath, int version)
{
    QFile file(versionPath);
    if (file.open(QIODevice::WriteOnly | QIODevice::Truncate))
        file.write(QByteArray::number(version));
}
} // namespace

SoundManager::SoundManager(QObject* parent)
    : QObject(parent)
{
    m_available = !QMediaDevices::audioOutputs().isEmpty();
    if (!m_available)
        qWarning() << "SoundManager: No audio output device detected; continuing silently.";

    loadSettings();
    ensureAssetsAndPreload();
}

SoundManager::~SoundManager() = default;

qreal SoundManager::volume() const
{
    return m_volume;
}

bool SoundManager::isMuted() const
{
    return m_muted;
}

bool SoundManager::isAvailable() const
{
    return m_available;
}

QString SoundManager::fileBaseName(SoundId id)
{
    switch (id)
    {
    case SoundId::Click:
        return QStringLiteral("click");
    case SoundId::SwitchOn:
        return QStringLiteral("switch_on");
    case SoundId::SwitchOff:
        return QStringLiteral("switch_off");
    case SoundId::SliderTick:
        return QStringLiteral("slider_tick");
    case SoundId::DrawerOpen:
        return QStringLiteral("drawer_open");
    case SoundId::DrawerClose:
        return QStringLiteral("drawer_close");
    case SoundId::ViewSwitch:
        return QStringLiteral("view_switch");
    case SoundId::SceneActivate:
        return QStringLiteral("scene_activate");
    case SoundId::Success:
        return QStringLiteral("success");
    case SoundId::Error:
        return QStringLiteral("error");
    case SoundId::Alarm:
        return QStringLiteral("alarm");
    case SoundId::Startup:
        return QStringLiteral("startup");
    }
    return {};
}

QString SoundManager::resolveCacheDir()
{
    const QStringList candidates{
        QStandardPaths::writableLocation(QStandardPaths::AppDataLocation),
        QStandardPaths::writableLocation(QStandardPaths::AppLocalDataLocation),
        QStandardPaths::writableLocation(QStandardPaths::TempLocation) + QStringLiteral("/SmartHomeHouse")
    };

    for (const QString& base : candidates)
    {
        if (base.isEmpty())
            continue;
        const QString soundsDir = QDir(base).filePath(QStringLiteral("sounds"));
        if (QDir().mkpath(soundsDir))
            return soundsDir;
    }
    return {};
}

qreal SoundManager::perceptualToLinear(qreal volume)
{
    const qreal clamped = std::clamp(volume, 0.0, 1.0);
#if QT_VERSION >= QT_VERSION_CHECK(6, 7, 0)
    return static_cast<qreal>(QtAudio::convertVolume(
        static_cast<float>(clamped),
        QtAudio::LogarithmicVolumeScale,
        QtAudio::LinearVolumeScale
    ));
#else
    return static_cast<qreal>(QAudio::convertVolume(
        static_cast<float>(clamped),
        QAudio::LogarithmicVolumeScale,
        QAudio::LinearVolumeScale
    ));
#endif
}

void SoundManager::loadSettings()
{
    QSettings settings;
    const qreal storedVolume = settings.value(QString::fromLatin1(kSettingsVolumeKey), kDefaultVolume).toDouble();
    m_volume = std::clamp(storedVolume, 0.0, 1.0);
    m_muted = settings.value(QString::fromLatin1(kSettingsMutedKey), false).toBool();
}

void SoundManager::saveSettings()
{
    QSettings settings;
    settings.setValue(QString::fromLatin1(kSettingsVolumeKey), m_volume);
    settings.setValue(QString::fromLatin1(kSettingsMutedKey), m_muted);
}

void SoundManager::ensureAssetsAndPreload()
{
    const QString overrideDir = QDir(QCoreApplication::applicationDirPath()).filePath(QStringLiteral("sounds"));
    const QString cacheDir = resolveCacheDir();
    const QString versionPath = cacheDir.isEmpty() ? QString() : QDir(cacheDir).filePath(QString::fromLatin1(kVersionFileName));
    const bool needsRegenerate = !cacheDir.isEmpty()
        && readCachedVersion(versionPath) != SoundSynthesizer::kFormatVersion;
    bool synthOk = true;

    for (SoundId id : kAllSoundIds)
    {
        const QString name = fileBaseName(id);
        if (name.isEmpty())
            continue;

        const QString wavName = name + QStringLiteral(".wav");
        const QString overridePath = QDir(overrideDir).filePath(wavName);
        QString sourcePath;

        if (QFileInfo::exists(overridePath) && QFileInfo(overridePath).isReadable())
        {
            sourcePath = overridePath;
        }
        else if (!cacheDir.isEmpty())
        {
            const QString cachedPath = QDir(cacheDir).filePath(wavName);
            if (needsRegenerate || !SoundSynthesizer::isValidWavFile(cachedPath))
            {
                QString error;
                if (!SoundSynthesizer::synthesizeByName(name, cachedPath, &error))
                {
                    qWarning() << "SoundManager:" << error;
                    synthOk = false;
                    continue;
                }
            }
            sourcePath = cachedPath;
        }
        else
        {
            qWarning() << "SoundManager: No writable directory for synthesized sound" << wavName;
            synthOk = false;
            continue;
        }

        auto* effect = new QSoundEffect(this);
        effect->setLoopCount(id == SoundId::Alarm ? QSoundEffect::Infinite : 1);
        effect->setVolume(m_muted ? 0.0 : perceptualToLinear(m_volume));

        connect(effect, &QSoundEffect::statusChanged, this, [this, effect, id, sourcePath]() {
            if (effect->status() == QSoundEffect::Error)
            {
                qWarning() << "SoundManager: Failed to load sound" << sourcePath;
                if (id == SoundId::Startup)
                    m_pendingStartup = false;
            }
            else if (effect->status() == QSoundEffect::Ready && id == SoundId::Startup && m_pendingStartup)
            {
                m_pendingStartup = false;
                if (!m_muted && m_volume > 0.0)
                    effect->play();
            }
        });

        effect->setSource(QUrl::fromLocalFile(sourcePath));
        m_effects.insert(id, effect);
    }

    if (!cacheDir.isEmpty() && needsRegenerate && synthOk)
        writeCachedVersion(versionPath, SoundSynthesizer::kFormatVersion);
}

void SoundManager::applyVolumeToEffects()
{
    const qreal linearVolume = m_muted ? 0.0 : perceptualToLinear(m_volume);
    for (QSoundEffect* effect : std::as_const(m_effects))
    {
        if (effect)
            effect->setVolume(linearVolume);
    }
}

QSoundEffect* SoundManager::effectFor(SoundId id) const
{
    return m_effects.value(id, nullptr);
}

void SoundManager::play(SoundId id)
{
    if (m_muted || m_volume <= 0.0)
        return;

    QSoundEffect* effect = effectFor(id);
    if (!effect || effect->status() == QSoundEffect::Error)
        return;

    if (id == SoundId::SliderTick)
    {
        if (m_sliderTickTimer.isValid() && m_sliderTickTimer.elapsed() < kSliderTickCooldownMs)
            return;
        m_sliderTickTimer.restart();
    }

    if (id == SoundId::Alarm)
    {
        if (effect->isPlaying())
            return;
    }
    else if (effect->status() == QSoundEffect::Loading)
    {
        if (id == SoundId::Startup)
            m_pendingStartup = true;
        return;
    }
    else if (effect->isPlaying())
    {
        // Restart cleanly to prevent stacking, lag, or distortion on rapid clicks.
        effect->stop();
    }

    effect->play();
}

void SoundManager::stop(SoundId id)
{
    if (id == SoundId::Startup)
        m_pendingStartup = false;

    QSoundEffect* effect = effectFor(id);
    if (effect && effect->isPlaying())
        effect->stop();
}

void SoundManager::setVolume(qreal volume)
{
    const qreal clamped = std::clamp(volume, 0.0, 1.0);
    if (qAbs(clamped - m_volume) < 0.0001)
        return;

    m_volume = clamped;
    applyVolumeToEffects();
    saveSettings();
    emit volumeChanged();
}

void SoundManager::setMuted(bool muted)
{
    if (m_muted == muted)
        return;

    m_muted = muted;
    applyVolumeToEffects();
    if (m_muted)
    {
        m_pendingStartup = false;
        for (QSoundEffect* effect : std::as_const(m_effects))
        {
            if (effect && effect->isPlaying())
                effect->stop();
        }
    }
    saveSettings();
    emit mutedChanged();
}

void SoundManager::playStartupOnce()
{
    if (m_startupPlayed)
        return;

    m_startupPlayed = true;
    play(SoundId::Startup);
}

void SoundManager::onBackendError(const QString& error)
{
    if (!error.isEmpty())
        play(SoundId::Error);
}

void SoundManager::onAlarmTriggered()
{
    play(SoundId::Alarm);
}

void SoundManager::onAlarmDismissed()
{
    stop(SoundId::Alarm);
}
