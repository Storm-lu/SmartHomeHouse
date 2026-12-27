#ifndef SOUNDMANAGER_H
#define SOUNDMANAGER_H

#include <QElapsedTimer>
#include <QHash>
#include <QObject>
#include <QString>
#include <QStringList>
#include <QVector>
#include <QtQml/qqmlregistration.h>

class QSoundEffect;
class QTimer;
class QVariantAnimation;

// GUI-layer audio service. All production cues are preloaded QSoundEffect
// instances embedded as WAV resources (with optional <exeDir>/sounds/*.wav
// overrides). It owns master volume/mute persistence, per-cue cooldowns,
// a four-voice concurrency cap, and fades for the curtain-motor/fan loops.
class SoundManager : public QObject
{
    Q_OBJECT
    QML_NAMED_ELEMENT(SoundManager)
    QML_UNCREATABLE("SoundManager is injected by AppBootstrap")
    Q_PROPERTY(qreal volume READ volume WRITE setVolume NOTIFY volumeChanged)
    Q_PROPERTY(bool muted READ isMuted WRITE setMuted NOTIFY mutedChanged)
    Q_PROPERTY(bool available READ isAvailable CONSTANT)

public:
    enum class SoundId
    {
        Click,
        TabSwitch,
        SliderTick,
        BrightnessTick,
        EditorPlace,
        EditorUndo,
        DrawerOpen,
        DrawerClose,
        ViewSwitch,
        LightOn,
        LightOff,
        AcBeep,
        AcFan,
        CurtainMotor,
        DoorLock,
        DoorUnlock,
        KeypadArm,
        KeypadDisarm,
        Relay,
        SceneOn,
        SceneOff,
        Success,
        Error,
        SceneHome,
        SceneAway,
        SceneSleep,
        SceneMovie
    };
    Q_ENUM(SoundId)

    explicit SoundManager(QObject* parent = nullptr);
    ~SoundManager() override;

    qreal volume() const;
    bool isMuted() const;
    bool isAvailable() const;

    Q_INVOKABLE void play(SoundId id);
    Q_INVOKABLE void stop(SoundId id);
    // Looping cues only (AcFan, CurtainMotor). durationMs == 0 loops until
    // stopLoop() is called; a positive duration fades out to finish on time.
    // delayMs postpones the start (used to let the AC acknowledgement beep
    // finish before its fan fades in).
    Q_INVOKABLE void startLoop(SoundId id, int durationMs = 0, int delayMs = 0);
    Q_INVOKABLE void stopLoop(SoundId id);
    // State-aware cleanup used after backend actions that may turn devices off
    // outside their own cards (room/all-off, scenes, undo). It only stops a
    // loop; starting remains an explicit device-card interaction.
    Q_INVOKABLE void syncLoopState(SoundId id, bool shouldPlay);
    Q_INVOKABLE void setVolume(qreal volume);
    Q_INVOKABLE void setMuted(bool muted);

signals:
    void volumeChanged();
    void mutedChanged();

private:
    struct ActiveVoice
    {
        SoundId id = SoundId::Click;
        QSoundEffect* effect = nullptr;
    };

    static QStringList fileNames(SoundId id);
    static bool isLoop(SoundId id);
    static qreal baseVolume(SoundId id);
    static int fadeInMs(SoundId id);
    static int fadeOutMs(SoundId id);
    static int cooldownMs(SoundId id);
    static qreal perceptualToLinear(qreal volume);

    void loadSettings();
    void saveSettings();
    void ensureAssetsAndPreload();
    qreal effectiveVolume(SoundId id) const;
    void applyVolumeToEffects();
    void applyVolumeFor(SoundId id);
    void ensureVoiceSlot(SoundId id, QSoundEffect* effect);
    void removeActiveVoice(QSoundEffect* effect);
    void stopLoopNow(SoundId id);
    void stopLoopEffects(SoundId id);
    void fadeLoop(SoundId id, qreal target, int durationMs, bool stopAfter);
    void cancelLoopFade(SoundId id);
    void scheduleLoopStop(SoundId id, int durationMs);
    void cancelLoopStopTimer(SoundId id);
    void cancelLoopStartTimer(SoundId id);

    QHash<SoundId, QVector<QSoundEffect*>> m_effects;
    QHash<SoundId, qreal> m_loopFade;
    QHash<SoundId, QVariantAnimation*> m_fadeAnimations;
    QHash<SoundId, QTimer*> m_loopTimers;
    QHash<SoundId, QTimer*> m_loopStartTimers;
    QHash<SoundId, qint64> m_lastTriggerMs;
    QVector<ActiveVoice> m_activeVoices;
    QElapsedTimer m_clock;
    int m_clickIndex = 0;
    qreal m_volume = 0.80;
    bool m_muted = false;
    bool m_available = false;
};

#endif // SOUNDMANAGER_H
