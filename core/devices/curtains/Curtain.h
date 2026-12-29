#ifndef CURTAIN_H
#define CURTAIN_H

#include "../base/Device.h"

class Curtain : public Device
{
    Q_OBJECT

    Q_PROPERTY(
        int opening
        READ opening
        WRITE setOpening
        NOTIFY openingChanged
    )
public:
    explicit Curtain(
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

    int opening() const;

public slots:
    bool setPowered(bool powered) override;
    void setOpening(int opening);

signals:
    void openingChanged();

private:
    int m_opening = 60;
};

#endif // CURTAIN_H
