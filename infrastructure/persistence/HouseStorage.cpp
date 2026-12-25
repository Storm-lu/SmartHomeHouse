#include "HouseStorage.h"

#include "../../core/layout/HouseDocument.h"

#include <QCoreApplication>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QSaveFile>
#include <QStandardPaths>
#include <QUuid>

#include <algorithm>

namespace
{
	QString resolvedBaseDir(const QString& baseDir)
	{
		return baseDir.trimmed().isEmpty()
			? HouseStorage::defaultHousesDirectory()
			: baseDir.trimmed();
	}

	QString sanitizedId(const QString& id)
	{
		QString result = id.trimmed();
		result.replace(QLatin1Char('/'), QLatin1Char('_'));
		result.replace(QLatin1Char('\\'), QLatin1Char('_'));
		result.replace(QLatin1Char(':'), QLatin1Char('_'));
		result.replace(QStringLiteral(".."), QStringLiteral("_"));
		return result;
	}
}

QString HouseStorage::defaultHousesDirectory()
{
	const QString base = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation);
	if (!base.isEmpty())
		return QDir(base).filePath(QStringLiteral("houses"));
	return QDir(QCoreApplication::applicationDirPath()).filePath(QStringLiteral("houses"));
}

QString HouseStorage::filePathForHouse(const QString& houseId, const QString& baseDir)
{
	return QDir(resolvedBaseDir(baseDir)).filePath(sanitizedId(houseId) + QStringLiteral(".json"));
}

QString HouseStorage::draftPathForHouse(const QString& houseId, const QString& baseDir)
{
	return QDir(resolvedBaseDir(baseDir)).filePath(
		QStringLiteral(".drafts/") + sanitizedId(houseId) + QStringLiteral(".draft.json")
	);
}

QList<HouseSummary> HouseStorage::listHouses(const QString& baseDir)
{
	QList<HouseSummary> summaries;
	const QDir dir(resolvedBaseDir(baseDir));
	if (!dir.exists())
		return summaries;

	const QFileInfoList entries = dir.entryInfoList(
		QStringList{ QStringLiteral("*.json") },
		QDir::Files | QDir::Readable,
		QDir::Time
	);

	for (const QFileInfo& info : entries)
	{
		HouseSummary summary;
		summary.filePath = info.absoluteFilePath();
		summary.id = info.completeBaseName();

		std::unique_ptr<HouseDocument> doc;
		QString error;
		if (loadFromFile(info.absoluteFilePath(), doc, error))
		{
			summary.id = doc->id();
			summary.name = doc->name();
			summary.updatedAt = doc->updatedAt();
			summary.roomCount = static_cast<int>(doc->rooms().size());
			summary.deviceCount = static_cast<int>(doc->devices().size());
			summary.valid = true;
		}
		else
		{
			summary.name = info.completeBaseName();
			summary.valid = false;
			summary.errorMessage = error;
		}
		summaries.append(summary);
	}

	std::sort(summaries.begin(), summaries.end(), [](const HouseSummary& a, const HouseSummary& b) {
		if (a.valid != b.valid)
			return a.valid;
		return a.updatedAt > b.updatedAt;
	});
	return summaries;
}

bool HouseStorage::saveAtomic(const HouseDocument& doc, const QString& path, QString& error)
{
	const QString target = path.trimmed();
	if (target.isEmpty())
	{
		error = QStringLiteral("保存路径不能为空");
		return false;
	}

	const QFileInfo info(target);
	if (!QDir().mkpath(info.absolutePath()))
	{
		error = QStringLiteral("无法创建保存目录：") + info.absolutePath();
		return false;
	}

	const QByteArray bytes = doc.serialize();
	QSaveFile file(target);
	file.setDirectWriteFallback(true);
	if (!file.open(QIODevice::WriteOnly))
	{
		error = QStringLiteral("无法写入文件：") + target + QStringLiteral("（") + file.errorString() + QStringLiteral("）");
		return false;
	}
	if (file.write(bytes) != bytes.size())
	{
		file.cancelWriting();
		error = QStringLiteral("写入房屋文件失败：") + file.errorString();
		return false;
	}
	if (!file.commit())
	{
		error = QStringLiteral("提交保存文件失败：") + file.errorString();
		return false;
	}
	return true;
}

bool HouseStorage::saveHouse(const HouseDocument& doc, QString& error, const QString& baseDir)
{
	if (doc.id().trimmed().isEmpty())
	{
		error = QStringLiteral("房屋 ID 不能为空");
		return false;
	}
	if (doc.id() == QStringLiteral("default"))
	{
		error = QStringLiteral("内置默认房屋为只读，无法覆盖");
		return false;
	}
	return saveAtomic(doc, filePathForHouse(doc.id(), baseDir), error);
}

bool HouseStorage::loadFromFile(
	const QString& path,
	std::unique_ptr<HouseDocument>& doc,
	QString& error
)
{
	const QString target = path.trimmed();
	QFile file(target);
	if (target.isEmpty() || !file.exists())
	{
		error = QStringLiteral("文件不存在：") + target;
		return false;
	}
	if (!file.open(QIODevice::ReadOnly))
	{
		error = QStringLiteral("无法读取文件：") + file.errorString();
		return false;
	}
	const QByteArray bytes = file.readAll();
	file.close();

	auto candidate = std::make_unique<HouseDocument>();
	if (!candidate->deserialize(bytes, error))
		return false;

	doc = std::move(candidate);
	return true;
}

bool HouseStorage::loadHouse(
	const QString& houseId,
	std::unique_ptr<HouseDocument>& doc,
	QString& error,
	const QString& baseDir
)
{
	return loadFromFile(filePathForHouse(houseId, baseDir), doc, error);
}

bool HouseStorage::deleteHouse(
	const QString& houseId,
	QString& error,
	const QString& baseDir
)
{
	if (houseId == QStringLiteral("default"))
	{
		error = QStringLiteral("内置默认房屋无法删除");
		return false;
	}
	const QString path = filePathForHouse(houseId, baseDir);
	QFile file(path);
	if (!file.exists())
	{
		error = QStringLiteral("房屋文件不存在");
		return false;
	}
	if (!file.remove())
	{
		error = QStringLiteral("无法删除房屋文件：") + file.errorString();
		return false;
	}
	removeDraft(houseId, baseDir);
	return true;
}

bool HouseStorage::importHouse(
	const QString& sourcePath,
	std::unique_ptr<HouseDocument>& imported,
	QString& error,
	const QString& baseDir
)
{
	std::unique_ptr<HouseDocument> loaded;
	if (!loadFromFile(sourcePath, loaded, error))
		return false;

	// Avoid colliding with built-in default or an existing custom house file.
	if (loaded->id() == QStringLiteral("default")
		|| QFile::exists(filePathForHouse(loaded->id(), baseDir)))
	{
		loaded->setId(QUuid::createUuid().toString(QUuid::WithoutBraces));
	}
	loaded->touchUpdatedAt();
	if (!saveHouse(*loaded, error, baseDir))
		return false;

	imported = std::move(loaded);
	return true;
}

bool HouseStorage::exportHouse(
	const QString& houseId,
	const QString& destPath,
	QString& error,
	const QString& baseDir
)
{
	std::unique_ptr<HouseDocument> loaded;
	if (!loadHouse(houseId, loaded, error, baseDir))
		return false;
	return saveAtomic(*loaded, destPath, error);
}

bool HouseStorage::saveDraft(const HouseDocument& doc, QString& error, const QString& baseDir)
{
	if (doc.id().trimmed().isEmpty() || doc.id() == QStringLiteral("default"))
		return false;
	return saveAtomic(doc, draftPathForHouse(doc.id(), baseDir), error);
}

bool HouseStorage::hasDraft(const QString& houseId, const QString& baseDir)
{
	return QFile::exists(draftPathForHouse(houseId, baseDir));
}

bool HouseStorage::loadDraft(
	const QString& houseId,
	std::unique_ptr<HouseDocument>& doc,
	QString& error,
	const QString& baseDir
)
{
	return loadFromFile(draftPathForHouse(houseId, baseDir), doc, error);
}

void HouseStorage::removeDraft(const QString& houseId, const QString& baseDir)
{
	const QString path = draftPathForHouse(houseId, baseDir);
	if (QFile::exists(path))
		QFile::remove(path);
}
