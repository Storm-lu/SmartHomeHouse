#ifndef LIGHT_H
#define LIGHT_H

#include "../base/Device.h"

class Light : public Device
{
    Q_OBJECT

    Q_PROPERTY(
        int brightness
        READ brightness
        WRITE setBrightness
        NOTIFY brightnessChanged
    )
    Q_PROPERTY(
        int colorTemp
        READ colorTemp
        WRITE setColorTemp
        NOTIFY colorTempChanged
    )
public:
    explicit Light(
        const QString& id,
        const QString& name,
        QObject* parent = nullptr
    );

    QString deviceType() const override;
    QString describe() const override;
    QVariantList tunableProperties() const override;
    bool validateAction(const QString& key, const QVariant& value, QString& error) const override;
    bool applyAction(const QString& key, const QVariant& value, QString& error) override;
    bool isLightSource() const override;
    MountingType mountingType() const override;
    bool defaultPoweredOn() const override;

    int brightness() const;
    int colorTemp() const;

public slots:
	bool setPowered(bool powered) override;
	void setBrightness(int brightness);
	void setColorTemp(int colorTemp);

signals:
	void brightnessChanged();
	void colorTempChanged();

private:
    int m_brightness = 80;
    int m_colorTemp = 4000;
};

#endif // LIGHT_H
