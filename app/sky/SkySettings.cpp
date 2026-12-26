#include "SkySettings.h"

#include <QDate>
#include <QDir>
#include <QSettings>
#include <QStandardPaths>

namespace {
const char* const kMeteorShowerKey = "effects/meteorShowerEnabled";
const char* const kSnowfallKey = "effects/snowfallEnabled";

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
	const bool winterDefault = isWinterMonth(QDate::currentDate().month());
	m_snowfallEnabled = m_settings
		? m_settings->value(QLatin1String(kSnowfallKey), winterDefault).toBool()
		: winterDefault;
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

bool SkySettings::snowfallEnabled() const
{
	return m_snowfallEnabled;
}

void SkySettings::setSnowfallEnabled(bool enabled)
{
	if (m_snowfallEnabled == enabled)
		return;
	m_snowfallEnabled = enabled;
	if (m_settings) {
		m_settings->setValue(QLatin1String(kSnowfallKey), enabled);
		m_settings->sync();
	}
	emit snowfallEnabledChanged();
}

bool SkySettings::isWinterMonth(int month)
{
	return month == 12 || month == 1 || month == 2;
}
