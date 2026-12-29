#ifndef AIRCONDITIONER_H
#define AIRCONDITIONER_H

#include "../base/Device.h"
#include <QStringList>

class AirConditioner : public Device
{
    Q_OBJECT

    Q_PROPERTY(
        int targetTemperature
        READ targetTemperature
        WRITE setTargetTemperature
        NOTIFY targetTemperatureChanged
    )
    Q_PROPERTY(
        QString mode
        READ mode
        WRITE setMode
        NOTIFY modeChanged
    )
public:
    explicit AirConditioner(
        const QString& id,
        const QString& name,
        QObject* parent = nullptr
    );

    QString deviceType() const override;
    QString describe() const override;
    QVariantList tunableProperties() const override;
    bool validateAction(const QString& key, const QVariant& value, QString& error) const override;
    bool applyAction(const QString& key, const QVariant& value, QString& error) override;
    MountingType mountingType() const override;

    int targetTemperature() const;
    QString mode() const;
    static const QStringList& supportedModes();

public slots:
    bool setPowered(bool powered) override;
    void setTargetTemperature(int targetTemperature);
    void setMode(const QString& mode);

signals:
    void targetTemperatureChanged();
    void modeChanged();

private:
    int m_targetTemperature = 26;
    QString m_mode;
};

#endif // AIRCONDITIONER_H
