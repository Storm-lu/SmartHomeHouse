#ifndef CEILINGFAN_H
#define CEILINGFAN_H

#include "../base/Device.h"

class CeilingFan : public Device
{
    Q_OBJECT

    Q_PROPERTY(
        int speed
        READ speed
        WRITE setSpeed
        NOTIFY speedChanged
    )
public:
    explicit CeilingFan(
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

    int speed() const;

public slots:
    bool setPowered(bool powered) override;
    void setSpeed(int speed);

signals:
    void speedChanged();

private:
    int m_speed = 2;
};

#endif // CEILINGFAN_H
