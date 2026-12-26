#include "SkySettings.h"

#include <QDir>
#include <QSettings>
#include <QStandardPaths>

namespace {
const char* const kMeteorShowerKey = "effects/meteorShowerEnabled";

// Use an explicit, portable INI file under the application's local data
// directory so the preference also persists in restricted launch environments
// that deny registry writes.
std::unique_ptr<QSettings> createUserSettings()
{
	const QString directory = QStandardPaths::writableLocation(QStandardPaths::AppLocalDataLocation);
	if (!directory.isEmpty())
		QDir().mkpath(directory);
	return std::make_unique<QSettings>(QDir(directory).filePath(QStringLiteral("sky-settings.ini")),
	                                   QSettings::IniFormat);
}
}

SkySettings::SkySettings(QObject* parent)
	: SkySettings(createUserSettings(), parent)
{
}

SkySettings::SkySettings(std::unique_ptr<QSettings> settings, QObject* parent)
	: QObject(parent)
	, m_settings(std::move(settings))
{
	if (m_settings)
		m_meteorShowerEnabled = m_settings->value(QLatin1String(kMeteorShowerKey), true).toBool();
}

SkySettings::~SkySettings() = default;

bool SkySettings::meteorShowerEnabled() const
{
	return m_meteorShowerEnabled;
}

void SkySettings::setMeteorShowerEnabled(bool enabled)
{
	if (m_meteorShowerEnabled == enabled)
		return;
	m_meteorShowerEnabled = enabled;
	if (m_settings) {
		m_settings->setValue(QLatin1String(kMeteorShowerKey), enabled);
		m_settings->sync();
	}
	emit meteorShowerEnabledChanged();
}
