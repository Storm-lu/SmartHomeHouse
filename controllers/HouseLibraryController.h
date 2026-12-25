#ifndef HOUSELIBRARYCONTROLLER_H
#define HOUSELIBRARYCONTROLLER_H

#include "../core/layout/HouseDocument.h"

#include <QObject>
#include <QString>
#include <QTimer>
#include <QVariantList>
#include <QVariantMap>

#include <memory>

class SmartHomeController;

// Manages the user's saved custom houses, read-only default entry, import/export,
// and non-destructive switching of the live SmartHomeController.
class HouseLibraryController : public QObject
{
	Q_OBJECT
	Q_PROPERTY(QVariantList houses READ houses NOTIFY housesChanged)
	Q_PROPERTY(QString activeHouseId READ activeHouseId NOTIFY activeHouseChanged)
	Q_PROPERTY(QString activeHouseName READ activeHouseName NOTIFY activeHouseChanged)
	Q_PROPERTY(bool isDefaultHouse READ isDefaultHouse NOTIFY activeHouseChanged)
	Q_PROPERTY(QVariantMap activeLayout READ activeLayout NOTIFY activeLayoutChanged)
	Q_PROPERTY(QString housesDirectory READ housesDirectory CONSTANT)

public:
	explicit HouseLibraryController(
		SmartHomeController* smartHomeController,
		QObject* parent = nullptr
	);
	~HouseLibraryController() override;

	QVariantList houses() const;
	QString activeHouseId() const;
	QString activeHouseName() const;
	bool isDefaultHouse() const;
	QVariantMap activeLayout() const;
	QString housesDirectory() const;

	Q_INVOKABLE void refresh();
	Q_INVOKABLE QString createBlankHouse(const QString& name);
	Q_INVOKABLE QString renameHouse(const QString& id, const QString& newName);
	Q_INVOKABLE QString duplicateHouse(const QString& id);
	Q_INVOKABLE QString deleteHouse(const QString& id);
	Q_INVOKABLE QString importHouse(const QString& filePathOrUrl);
	Q_INVOKABLE QString exportHouse(const QString& id, const QString& destPathOrUrl);
	Q_INVOKABLE QString selectHouse(const QString& id);
	Q_INVOKABLE QString validateHouseForUse(const QString& id) const;
	Q_INVOKABLE QVariantList validationIssuesForHouse(const QString& id) const;
	Q_INVOKABLE QString lastCreatedHouseId() const;
	Q_INVOKABLE void reloadIfActive(const QString& id);
	Q_INVOKABLE void persistActiveCustomState();

	// Optional storage directory override (for unit tests).
	void setStorageDirectory(const QString& dir);

	static QVariantMap buildLayoutSnapshot(const HouseDocument& doc);
	static QVariantList issuesToVariantList(const QList<ValidationIssue>& issues);

signals:
	void housesChanged();
	void activeHouseChanged();
	void activeLayoutChanged();

private slots:
	void onSmartHomeStateChanged();

private:
	static QString normalizeFilePath(const QString& pathOrUrl);

	SmartHomeController* m_smartHome = nullptr;
	std::unique_ptr<HouseDocument> m_activeCustomDoc;
	QVariantMap m_activeLayout;
	QString m_storageDir;
	QString m_lastCreatedId;
	QTimer m_persistTimer;
	bool m_suppressSync = false;
};

#endif // HOUSELIBRARYCONTROLLER_H
