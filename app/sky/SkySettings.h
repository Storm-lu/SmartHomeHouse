#ifndef SKYSETTINGS_H
#define SKYSETTINGS_H

#include <QObject>
#include <QtQml/qqmlregistration.h>

#include <memory>

class QSettings;

// Persistent preferences for the sky/weather layers.  The defaults are chosen
// so a fresh install and every existing v1.0 configuration gets the intended
// out-of-the-box experience without a migration step.
class SkySettings : public QObject
{
	Q_OBJECT
	QML_NAMED_ELEMENT(SkySettings)
	QML_UNCREATABLE("SkySettings is injected by AppBootstrap")
	Q_PROPERTY(bool meteorShowerEnabled READ meteorShowerEnabled WRITE setMeteorShowerEnabled NOTIFY meteorShowerEnabledChanged FINAL)
	Q_PROPERTY(bool snowfallEnabled READ snowfallEnabled WRITE setSnowfallEnabled NOTIFY snowfallEnabledChanged FINAL)

public:
	explicit SkySettings(QObject* parent = nullptr);
	// Test seam: lets tests use an isolated INI file instead of the user profile.
	explicit SkySettings(std::unique_ptr<QSettings> settings, QObject* parent = nullptr);
	~SkySettings() override;

	bool meteorShowerEnabled() const;
	void setMeteorShowerEnabled(bool enabled);
	bool snowfallEnabled() const;
	void setSnowfallEnabled(bool enabled);
	static bool isWinterMonth(int month);

signals:
	void meteorShowerEnabledChanged();
	void snowfallEnabledChanged();

private:
	std::unique_ptr<QSettings> m_settings;
	bool m_meteorShowerEnabled = true;
	bool m_snowfallEnabled = false;
};

#endif // SKYSETTINGS_H
