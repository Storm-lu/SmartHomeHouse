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
public:
    explicit Light(
        const QString& id,
        const QString& name,
        QObject* parent = nullptr
    );

    QString deviceType() const override;

    int brightness() const;

public slots:
	void setBrightness(int brightness);

signals:
	void brightnessChanged();

private:
    int m_brightness = 100;
};

#endif // LIGHT_H