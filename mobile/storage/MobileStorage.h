#ifndef MOBILESTORAGE_H
#define MOBILESTORAGE_H

#include <QObject>
#include <QString>

// Mobile-only path helper. Persistence itself stays shared with the desktop:
// relative configuration names are resolved under QStandardPaths::AppDataLocation
// instead of the process working directory (which is not writable on Android).
class MobileStorage : public QObject
{
	Q_OBJECT

public:
	explicit MobileStorage(QObject* parent = nullptr);

	Q_INVOKABLE QString resolvePath(const QString& path) const;
};

#endif // MOBILESTORAGE_H
