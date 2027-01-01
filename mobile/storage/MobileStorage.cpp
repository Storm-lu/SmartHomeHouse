#include "MobileStorage.h"

#include <QDir>
#include <QStandardPaths>

MobileStorage::MobileStorage(QObject* parent)
	: QObject(parent)
{
}

QString MobileStorage::resolvePath(const QString& path) const
{
	const QString trimmed = path.trimmed();
	if (trimmed.isEmpty())
		return QString();

	if (!QDir::isRelativePath(trimmed))
		return trimmed;

	const QString base = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation);
	if (base.isEmpty())
		return trimmed;

	const QDir directory(base);
	if (!directory.exists())
		QDir().mkpath(base);

	// QDir::cleanPath removes benign "./" and "folder/../" segments while
	// keeping the caller's relative path anchored at AppDataLocation.
	return directory.absoluteFilePath(QDir::cleanPath(trimmed));
}
