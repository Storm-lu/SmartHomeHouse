#ifndef SOUNDMANAGER_H
#define SOUNDMANAGER_H

#include <QElapsedTimer>
#include <QHash>
#include <QObject>
#include <QString>
#include <QtQml/qqmlregistration.h>

class QSoundEffect;

// GUI-layer audio service owning all preloaded QSoundEffect instances, volume
// and mute persistence (QSettings), throttling, and optional override loading
// from <exeDir>/sounds/. Injected into QML/widgets without globals.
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
        SwitchOn,
        SwitchOff,
        SliderTick,
        DrawerOpen,
        DrawerClose,
        ViewSwitch,
        SceneActivate,
        Success,
        Error,
        Alarm,
        Startup
    };
    Q_ENUM(SoundId)

    explicit SoundManager(QObject* parent = nullptr);
    ~SoundManager() override;

    qreal volume() const;
    bool isMuted() const;
    bool isAvailable() const;

    Q_INVOKABLE void play(SoundId id);
    Q_INVOKABLE void stop(SoundId id);
    Q_INVOKABLE void setVolume(qreal volume);
    Q_INVOKABLE void setMuted(bool muted);
    Q_INVOKABLE void playStartupOnce();

public slots:
    // GUI-layer slots for future backend error/alarm signals so the core
    // library never has to depend on Qt Multimedia.
    void onBackendError(const QString& error);
    void onAlarmTriggered();
    void onAlarmDismissed();

signals:
    void volumeChanged();
    void mutedChanged();

private:
    static QString fileBaseName(SoundId id);
    static QString resolveCacheDir();
    static qreal perceptualToLinear(qreal volume);

    void loadSettings();
    void saveSettings();
    void ensureAssetsAndPreload();
    void applyVolumeToEffects();
    QSoundEffect* effectFor(SoundId id) const;

    QHash<SoundId, QSoundEffect*> m_effects;
    QElapsedTimer m_sliderTickTimer;
    qreal m_volume = 0.80;
    bool m_muted = false;
    bool m_available = false;
    bool m_startupPlayed = false;
    bool m_pendingStartup = false;
};

#endif // SOUNDMANAGER_H
