#ifndef SMARTTV_H
#define SMARTTV_H

#include "../base/Device.h"
#include <QStringList>

class SmartTV : public Device
{
    Q_OBJECT

    Q_PROPERTY(int volume READ volume WRITE setVolume NOTIFY volumeChanged)
    Q_PROPERTY(QString source READ source WRITE setSource NOTIFY sourceChanged)
public:
    explicit SmartTV(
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

    int volume() const;
    QString source() const;
    static const QStringList& supportedSources();

public slots:
    bool setPowered(bool powered) override;
    void setVolume(int volume);
    void setSource(const QString& source);

signals:
    void volumeChanged();
    void sourceChanged();

private:
    int m_volume = 40;
    QString m_source;
};

#endif // SMARTTV_H
