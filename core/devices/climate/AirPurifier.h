#ifndef AIRPURIFIER_H
#define AIRPURIFIER_H

#include "../base/Device.h"
#include <QStringList>

class AirPurifier : public Device
{
    Q_OBJECT

    Q_PROPERTY(QString mode READ mode WRITE setMode NOTIFY modeChanged)
    Q_PROPERTY(int pm25 READ pm25 NOTIFY pm25Changed)
public:
    explicit AirPurifier(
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

    QString mode() const;
    int pm25() const;
    static const QStringList& supportedModes();

public slots:
    bool setPowered(bool powered) override;
    void setMode(const QString& mode);

signals:
    void modeChanged();
    void pm25Changed();

private:
    void refreshSimulatedPm25();

    QString m_mode;
    int m_pm25 = 42;
};

#endif // AIRPURIFIER_H
