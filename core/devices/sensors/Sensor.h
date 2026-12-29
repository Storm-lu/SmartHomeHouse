#ifndef SENSOR_H
#define SENSOR_H

#include "../base/Device.h"

class Sensor : public Device
{
    Q_OBJECT

    Q_PROPERTY(QString sensorType READ sensorType CONSTANT)
    Q_PROPERTY(double reading READ reading NOTIFY readingChanged)
public:
    explicit Sensor(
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

    QString sensorType() const;
    double reading() const;

public slots:
    bool setPowered(bool powered) override;
    void setReading(double reading);

signals:
    void readingChanged();

private:
    QString m_sensorType;
    double m_reading = 24.5;
};

#endif // SENSOR_H
