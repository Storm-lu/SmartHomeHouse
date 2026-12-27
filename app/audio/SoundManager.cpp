#include "SoundManager.h"

#include <QAudioDevice>
#include <QCoreApplication>
#include <QDebug>
#include <QDir>
#include <QElapsedTimer>
#include <QFileInfo>
#include <QMediaDevices>
#include <QSettings>
#include <QSoundEffect>
#include <QTimer>
#include <QUrl>
#include <QVariantAnimation>

#if QT_VERSION >= QT_VERSION_CHECK(6, 7, 0)
#include <QtAudio>
#else
#include <QAudio>
#endif

#include <algorithm>
#include <array>

namespace
{
constexpr qreal kDefaultVolume = 0.80;
constexpr int kMaxConcurrentVoices = 4;
constexpr int kDefaultCooldownMs = 60;
constexpr int kSliderTickCooldownMs = 80;
constexpr auto kSettingsVolumeKey = "audio/volume";
constexpr auto kSettingsMutedKey = "audio/muted";

constexpr std::array<SoundManager::SoundId, 27> kAllSoundIds{
    SoundManager::SoundId::Click,
    SoundManager::SoundId::TabSwitch,
    SoundManager::SoundId::SliderTick,
    SoundManager::SoundId::BrightnessTick,
    SoundManager::SoundId::EditorPlace,
    SoundManager::SoundId::EditorUndo,
    SoundManager::SoundId::DrawerOpen,
    SoundManager::SoundId::DrawerClose,
    SoundManager::SoundId::ViewSwitch,
    SoundManager::SoundId::LightOn,
    SoundManager::SoundId::LightOff,
    SoundManager::SoundId::AcBeep,
    SoundManager::SoundId::AcFan,
    SoundManager::SoundId::CurtainMotor,
    SoundManager::SoundId::DoorLock,
    SoundManager::SoundId::DoorUnlock,
    SoundManager::SoundId::KeypadArm,
    SoundManager::SoundId::KeypadDisarm,
    SoundManager::SoundId::Relay,
    SoundManager::SoundId::SceneOn,
    SoundManager::SoundId::SceneOff,
    SoundManager::SoundId::Success,
    SoundManager::SoundId::Error,
    SoundManager::SoundId::SceneHome,
    SoundManager::SoundId::SceneAway,
    SoundManager::SoundId::SceneSleep,
    SoundManager::SoundId::SceneMovie
};

QUrl resolveSource(const QString& fileName)
{
    // Optional loose WAV next to the executable wins over the embedded resource.
    const QDir overrideDir(QDir(QCoreApplication::applicationDirPath()).filePath(QStringLiteral("sounds")));
    const QString overridePath = overrideDir.filePath(fileName);
    if (QFileInfo::exists(overridePath) && QFileInfo(overridePath).isReadable())
        return QUrl::fromLocalFile(overridePath);
    return QUrl(QStringLiteral("qrc:/sounds/%1").arg(fileName));
}
} // namespace

SoundManager::SoundManager(QObject* parent)
    : QObject(parent)
{
    m_clock.start();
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

QStringList SoundManager::fileNames(SoundId id)
{
    switch (id)
    {
    case SoundId::Click:
        return {QStringLiteral("ui/click_1.wav"), QStringLiteral("ui/click_2.wav"), QStringLiteral("ui/click_3.wav")};
    case SoundId::TabSwitch:
        return {QStringLiteral("ui/tab_switch.wav")};
    case SoundId::SliderTick:
        return {QStringLiteral("ui/slider_tick.wav")};
    case SoundId::BrightnessTick:
        return {QStringLiteral("ui/slider_tick.wav")};
    case SoundId::EditorPlace:
        return {QStringLiteral("ui/editor_place.wav")};
    case SoundId::EditorUndo:
        return {QStringLiteral("ui/editor_undo.wav")};
    case SoundId::DrawerOpen:
        return {QStringLiteral("ui/drawer_open.wav")};
    case SoundId::DrawerClose:
        return {QStringLiteral("ui/drawer_close.wav")};
    case SoundId::ViewSwitch:
        return {QStringLiteral("ui/view_switch.wav")};
    case SoundId::LightOn:
        return {QStringLiteral("device/light_on.wav")};
    case SoundId::LightOff:
        return {QStringLiteral("device/light_off.wav")};
    case SoundId::AcBeep:
        return {QStringLiteral("device/ac_beep.wav")};
    case SoundId::AcFan:
        return {QStringLiteral("device/ac_fan.wav")};
    case SoundId::CurtainMotor:
        return {QStringLiteral("device/curtain_motor.wav")};
    case SoundId::DoorLock:
        return {QStringLiteral("device/door_lock.wav")};
    case SoundId::DoorUnlock:
        return {QStringLiteral("device/door_unlock.wav")};
    case SoundId::KeypadArm:
        return {QStringLiteral("device/keypad_arm.wav")};
    case SoundId::KeypadDisarm:
        return {QStringLiteral("device/keypad_disarm.wav")};
    case SoundId::Relay:
        return {QStringLiteral("device/relay.wav")};
    case SoundId::SceneOn:
        return {QStringLiteral("ui/scene_on.wav")};
    case SoundId::SceneOff:
        return {QStringLiteral("ui/scene_off.wav")};
    case SoundId::Success:
        return {QStringLiteral("ui/success.wav")};
    case SoundId::Error:
        return {QStringLiteral("ui/error.wav")};
    case SoundId::SceneHome:
        return {QStringLiteral("scene/scene_home.wav")};
    case SoundId::SceneAway:
        return {QStringLiteral("scene/scene_away.wav")};
    case SoundId::SceneSleep:
        return {QStringLiteral("scene/scene_sleep.wav")};
    case SoundId::SceneMovie:
        return {QStringLiteral("scene/scene_movie.wav")};
    }
    return {};
}

bool SoundManager::isLoop(SoundId id)
{
    return id == SoundId::AcFan || id == SoundId::CurtainMotor;
}

qreal SoundManager::baseVolume(SoundId id)
{
    switch (id)
    {
    case SoundId::Click:
    case SoundId::TabSwitch:
    case SoundId::SliderTick:
    case SoundId::EditorPlace:
    case SoundId::EditorUndo:
    case SoundId::DrawerOpen:
    case SoundId::DrawerClose:
    case SoundId::ViewSwitch:
    case SoundId::SceneOn:
    case SoundId::SceneOff:
    case SoundId::Success:
        return 0.30;
    case SoundId::BrightnessTick:
        return 0.50;
    case SoundId::LightOn:
    case SoundId::LightOff:
    case SoundId::AcBeep:
    case SoundId::AcFan:
    case SoundId::CurtainMotor:
    case SoundId::DoorLock:
    case SoundId::DoorUnlock:
    case SoundId::KeypadArm:
    case SoundId::KeypadDisarm:
    case SoundId::Relay:
        return 0.50;
    case SoundId::Error:
    case SoundId::SceneHome:
    case SoundId::SceneAway:
    case SoundId::SceneSleep:
    case SoundId::SceneMovie:
        return 0.60;
    }
    return 0.50;
}

int SoundManager::fadeInMs(SoundId id)
{
    if (id == SoundId::AcFan)
        return 1000;
    if (id == SoundId::CurtainMotor)
        return 250;
    return 0;
}

int SoundManager::fadeOutMs(SoundId id)
{
    if (id == SoundId::AcFan)
        return 1200;
    if (id == SoundId::CurtainMotor)
        return 350;
    return 0;
}

int SoundManager::cooldownMs(SoundId id)
{
    return (id == SoundId::SliderTick || id == SoundId::BrightnessTick)
        ? kSliderTickCooldownMs : kDefaultCooldownMs;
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
    for (SoundId id : kAllSoundIds)
    {
        const QStringList names = fileNames(id);
        if (names.isEmpty())
            continue;

        QVector<QSoundEffect*> effects;
        for (const QString& fileName : names)
        {
            auto* effect = new QSoundEffect(this);
            effect->setLoopCount(isLoop(id) ? QSoundEffect::Infinite : 1);

            connect(effect, &QSoundEffect::playingChanged, this, [this, effect]() {
                if (!effect->isPlaying())
                    removeActiveVoice(effect);
            });
            connect(effect, &QSoundEffect::statusChanged, this, [effect, fileName]() {
                if (effect->status() == QSoundEffect::Error)
                    qWarning() << "SoundManager: Failed to load sound" << fileName;
            });

            effect->setSource(resolveSource(fileName));
            effects.append(effect);
        }
        m_effects.insert(id, effects);
        if (isLoop(id))
            m_loopFade.insert(id, 0.0);
    }

    applyVolumeToEffects();
}

qreal SoundManager::effectiveVolume(SoundId id) const
{
    if (m_muted)
        return 0.0;
    qreal gain = perceptualToLinear(m_volume) * baseVolume(id);
    if (isLoop(id))
        gain *= std::clamp(m_loopFade.value(id, 0.0), 0.0, 1.0);
    return std::clamp(gain, 0.0, 1.0);
}

void SoundManager::applyVolumeFor(SoundId id)
{
    const qreal gain = effectiveVolume(id);
    const QVector<QSoundEffect*> effects = m_effects.value(id);
    for (QSoundEffect* effect : effects)
    {
        if (effect)
            effect->setVolume(gain);
    }
}

void SoundManager::applyVolumeToEffects()
{
    for (SoundId id : kAllSoundIds)
        applyVolumeFor(id);
}

void SoundManager::removeActiveVoice(QSoundEffect* effect)
{
    m_activeVoices.erase(
        std::remove_if(m_activeVoices.begin(), m_activeVoices.end(),
                       [effect](const ActiveVoice& voice) { return voice.effect == effect; }),
        m_activeVoices.end());
}

void SoundManager::ensureVoiceSlot(SoundId id, QSoundEffect* effect)
{
    removeActiveVoice(effect);
    while (m_activeVoices.size() >= kMaxConcurrentVoices)
    {
        // Prefer evicting the oldest one-shot; only evict a loop when no
        // one-shot is active (there are at most two loops).
        int victim = 0;
        for (int i = 0; i < m_activeVoices.size(); ++i)
        {
            if (!isLoop(m_activeVoices.at(i).id))
            {
                victim = i;
                break;
            }
        }
        const ActiveVoice old = m_activeVoices.takeAt(victim);
        if (old.effect)
        {
            if (isLoop(old.id))
                stopLoopNow(old.id);
            else if (old.effect->isPlaying())
                old.effect->stop();
        }
        removeActiveVoice(old.effect);
    }
    m_activeVoices.append({id, effect});
}

void SoundManager::play(SoundId id)
{
    if (isLoop(id))
    {
        startLoop(id, 0);
        return;
    }
    if (m_muted || m_volume <= 0.0 || !m_available)
        return;

    const QVector<QSoundEffect*> effects = m_effects.value(id);
    if (effects.isEmpty())
        return;

    const qint64 now = m_clock.elapsed();
    const qint64 last = m_lastTriggerMs.value(id, -1000000);
    if (now - last < cooldownMs(id))
        return;

    QSoundEffect* effect = nullptr;
    if (id == SoundId::Click)
    {
        const int count = effects.size();
        effect = effects.at(m_clickIndex % count);
        m_clickIndex = (m_clickIndex + 1) % count;
    }
    else
    {
        effect = effects.first();
    }

    if (!effect || effect->status() == QSoundEffect::Error || effect->status() == QSoundEffect::Loading)
        return;

    m_lastTriggerMs.insert(id, now);
    ensureVoiceSlot(id, effect);
    if (effect->isPlaying())
        effect->stop();
    effect->play();
}

void SoundManager::stop(SoundId id)
{
    if (isLoop(id))
    {
        stopLoopNow(id);
        return;
    }

    const QVector<QSoundEffect*> effects = m_effects.value(id);
    for (QSoundEffect* effect : effects)
    {
        if (!effect)
            continue;
        if (effect->isPlaying())
            effect->stop();
        removeActiveVoice(effect);
    }
}

void SoundManager::startLoop(SoundId id, int durationMs, int delayMs)
{
    if (!isLoop(id))
    {
        play(id);
        return;
    }
    cancelLoopStartTimer(id);
    if (m_muted || m_volume <= 0.0 || !m_available)
        return;

    if (delayMs > 0)
    {
        QTimer* timer = m_loopStartTimers.value(id, nullptr);
        if (!timer)
        {
            timer = new QTimer(this);
            timer->setSingleShot(true);
            m_loopStartTimers.insert(id, timer);
        }
        timer->disconnect(this);
        connect(timer, &QTimer::timeout, this, [this, id, durationMs]() {
            startLoop(id, durationMs, 0);
        });
        timer->start(delayMs);
        return;
    }

    const QVector<QSoundEffect*> effects = m_effects.value(id);
    QSoundEffect* effect = effects.isEmpty() ? nullptr : effects.first();
    if (!effect || effect->status() == QSoundEffect::Error || effect->status() == QSoundEffect::Loading)
        return;

    cancelLoopStopTimer(id);
    if (!effect->isPlaying())
    {
        ensureVoiceSlot(id, effect);
        effect->play();
    }

    fadeLoop(id, 1.0, fadeInMs(id), false);
    if (durationMs > 0)
        scheduleLoopStop(id, durationMs);
}

void SoundManager::stopLoop(SoundId id)
{
    if (!isLoop(id))
        return;
    cancelLoopStartTimer(id);
    cancelLoopStopTimer(id);

    const QVector<QSoundEffect*> effects = m_effects.value(id);
    QSoundEffect* effect = effects.isEmpty() ? nullptr : effects.first();
    if (!effect || !effect->isPlaying())
    {
        m_loopFade.insert(id, 0.0);
        applyVolumeFor(id);
        return;
    }

    fadeLoop(id, 0.0, fadeOutMs(id), true);
}

void SoundManager::syncLoopState(SoundId id, bool shouldPlay)
{
    if (!isLoop(id) || shouldPlay)
        return;
    stopLoop(id);
}

void SoundManager::stopLoopNow(SoundId id)
{
    cancelLoopStartTimer(id);
    cancelLoopStopTimer(id);
    cancelLoopFade(id);
    stopLoopEffects(id);
}

void SoundManager::stopLoopEffects(SoundId id)
{
    const QVector<QSoundEffect*> effects = m_effects.value(id);
    for (QSoundEffect* effect : effects)
    {
        if (!effect)
            continue;
        if (effect->isPlaying())
            effect->stop();
        removeActiveVoice(effect);
    }
    m_loopFade.insert(id, 0.0);
    applyVolumeFor(id);
}

void SoundManager::fadeLoop(SoundId id, qreal target, int durationMs, bool stopAfter)
{
    cancelLoopFade(id);
    const qreal from = std::clamp(m_loopFade.value(id, 0.0), 0.0, 1.0);
    target = std::clamp(target, 0.0, 1.0);

    if (durationMs <= 0 || qAbs(from - target) < 0.001)
    {
        m_loopFade.insert(id, target);
        applyVolumeFor(id);
        if (stopAfter && target <= 0.0)
            stopLoopEffects(id);
        return;
    }

    auto* animation = new QVariantAnimation(this);
    animation->setStartValue(from);
    animation->setEndValue(target);
    animation->setDuration(durationMs);
    animation->setEasingCurve(stopAfter ? QEasingCurve::InQuad : QEasingCurve::OutCubic);
    m_fadeAnimations.insert(id, animation);

    connect(animation, &QVariantAnimation::valueChanged, this, [this, id](const QVariant& value) {
        m_loopFade.insert(id, value.toReal());
        applyVolumeFor(id);
    });
    connect(animation, &QVariantAnimation::finished, this, [this, id, animation, stopAfter, target]() {
        if (m_fadeAnimations.value(id) != animation)
            return;
        m_fadeAnimations.remove(id);
        m_loopFade.insert(id, target);
        if (stopAfter && target <= 0.0)
            stopLoopEffects(id);
        else
            applyVolumeFor(id);
        animation->deleteLater();
    });
    animation->start();
}

void SoundManager::cancelLoopFade(SoundId id)
{
    if (QVariantAnimation* animation = m_fadeAnimations.take(id))
    {
        animation->stop();
        animation->deleteLater();
    }
}

void SoundManager::scheduleLoopStop(SoundId id, int durationMs)
{
    cancelLoopStopTimer(id);
    QTimer* timer = m_loopTimers.value(id, nullptr);
    if (!timer)
    {
        timer = new QTimer(this);
        timer->setSingleShot(true);
        m_loopTimers.insert(id, timer);
    }
    timer->disconnect(this);
    connect(timer, &QTimer::timeout, this, [this, id]() { stopLoop(id); });
    timer->start(std::max(0, durationMs - fadeOutMs(id)));
}

void SoundManager::cancelLoopStopTimer(SoundId id)
{
    if (QTimer* timer = m_loopTimers.value(id, nullptr))
        timer->stop();
}

void SoundManager::cancelLoopStartTimer(SoundId id)
{
    if (QTimer* timer = m_loopStartTimers.value(id, nullptr))
        timer->stop();
}

void SoundManager::setVolume(qreal volume)
{
    const qreal clamped = std::clamp(volume, 0.0, 1.0);
    if (qAbs(clamped - m_volume) < 0.0001)
        return;

    if (clamped <= 0.0)
    {
        // Reaching zero through the volume slider is as silent as mute: stop
        // running loops and pending starts so raising the volume does not
        // unexpectedly resume them.
        for (SoundId id : kAllSoundIds)
        {
            if (isLoop(id))
                stopLoopNow(id);
        }
    }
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
    if (m_muted)
    {
        for (SoundId id : kAllSoundIds)
        {
            if (isLoop(id))
            {
                cancelLoopStartTimer(id);
                cancelLoopStopTimer(id);
                cancelLoopFade(id);
                m_loopFade.insert(id, 0.0);
            }
        }
        for (const QVector<QSoundEffect*>& effects : m_effects)
        {
            for (QSoundEffect* effect : effects)
            {
                if (effect && effect->isPlaying())
                    effect->stop();
            }
        }
        m_activeVoices.clear();
    }
    applyVolumeToEffects();
    saveSettings();
    emit mutedChanged();
}
