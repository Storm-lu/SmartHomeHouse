#ifndef HOUSESTORAGE_H
#define HOUSESTORAGE_H

#include "../../core/layout/LayoutTypes.h"

#include <QList>
#include <QString>

#include <memory>

class HouseDocument;

// Atomic JSON persistence for user-defined houses stored one file per house in
// QStandardPaths::AppDataLocation + "/houses/", plus autosave recovery drafts.
class HouseStorage
{
public:
	static QString defaultHousesDirectory();
	static QString filePathForHouse(const QString& houseId, const QString& baseDir = QString());
	static QString draftPathForHouse(const QString& houseId, const QString& baseDir = QString());

	static QList<HouseSummary> listHouses(const QString& baseDir = QString());

	static bool saveAtomic(
		const HouseDocument& doc,
		const QString& path,
		QString& error
	);
	static bool saveHouse(
		const HouseDocument& doc,
		QString& error,
		const QString& baseDir = QString()
	);
	static bool loadFromFile(
		const QString& path,
		std::unique_ptr<HouseDocument>& doc,
		QString& error
	);
	static bool loadHouse(
		const QString& houseId,
		std::unique_ptr<HouseDocument>& doc,
		QString& error,
		const QString& baseDir = QString()
	);
	static bool deleteHouse(
		const QString& houseId,
		QString& error,
		const QString& baseDir = QString()
	);

	static bool importHouse(
		const QString& sourcePath,
		std::unique_ptr<HouseDocument>& imported,
		QString& error,
		const QString& baseDir = QString()
	);
	static bool exportHouse(
		const QString& houseId,
		const QString& destPath,
		QString& error,
		const QString& baseDir = QString()
	);

	static bool saveDraft(
		const HouseDocument& doc,
		QString& error,
		const QString& baseDir = QString()
	);
	static bool hasDraft(const QString& houseId, const QString& baseDir = QString());
	static bool loadDraft(
		const QString& houseId,
		std::unique_ptr<HouseDocument>& doc,
		QString& error,
		const QString& baseDir = QString()
	);
	static void removeDraft(const QString& houseId, const QString& baseDir = QString());
};

#endif // HOUSESTORAGE_H
