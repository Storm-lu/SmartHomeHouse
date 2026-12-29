#ifndef DOORLOCK_H
#define DOORLOCK_H

#include "../base/Device.h"
#include <QStringList>

class DoorLock : public Device
{
    Q_OBJECT

    Q_PROPERTY(
        bool locked
        READ locked
        WRITE setLocked
        NOTIFY lockedChanged
    )
    Q_PROPERTY(
        bool armed
        READ armed
        WRITE setArmed
        NOTIFY armedChanged
    )
public:
    explicit DoorLock(
        const QString& id,
        const QString& name,
        QObject* parent = nullptr
    );

    QString deviceType() const override;
    QString describe() const override;
    QVariantList tunableProperties() const override;
    bool validateAction(const QString& key, const QVariant& value, QString& error) const override;
    bool applyAction(const QString& key, const QVariant& value, QString& error) override;
    bool isAlertActive() const override;
    QString alertMessage() const override;
    MountingType mountingType() const override;
    bool defaultPoweredOn() const override;

    bool locked() const;
    bool armed() const;
    static const QStringList& lockOptions();
    static const QStringList& armOptions();

public slots:
    bool setPowered(bool powered) override;
    void setLocked(bool locked);
    void setArmed(bool armed);

signals:
    void lockedChanged();
    void armedChanged();

private:
    static bool parseLockState(const QVariant& value, bool& locked);
    static bool parseArmState(const QVariant& value, bool& armed);

    bool m_locked = true;
    bool m_armed = true;
};

#endif // DOORLOCK_H
