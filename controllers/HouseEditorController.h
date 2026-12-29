#ifndef HOUSEEDITORCONTROLLER_H
#define HOUSEEDITORCONTROLLER_H

#include "../core/layout/HouseDocument.h"
#include "../core/layout/commands/CommandHistory.h"

#include <QObject>
#include <QString>
#include <QTimer>
#include <QVariant>
#include <QVariantList>
#include <QVariantMap>

#include <memory>

class HouseLibraryController;

// QML-facing controller for the 2D/3D house editor. Owns the working
// HouseDocument, CommandHistory undo/redo stack, draft autosave timer,
// and exposes flat Q_INVOKABLE editing operations.
class HouseEditorController : public QObject
{
	Q_OBJECT
	Q_PROPERTY(bool active READ isActive NOTIFY activeChanged)
	Q_PROPERTY(QString houseId READ houseId NOTIFY documentChanged)
	Q_PROPERTY(QString houseName READ houseName NOTIFY documentChanged)
	Q_PROPERTY(bool dirty READ isDirty NOTIFY stateChanged)
	Q_PROPERTY(bool canUndo READ canUndo NOTIFY stateChanged)
	Q_PROPERTY(bool canRedo READ canRedo NOTIFY stateChanged)
	Q_PROPERTY(QString undoDescription READ undoDescription NOTIFY stateChanged)
	Q_PROPERTY(QString redoDescription READ redoDescription NOTIFY stateChanged)
	Q_PROPERTY(QString activeTool READ activeTool WRITE setActiveTool NOTIFY toolChanged)
	Q_PROPERTY(QString pendingRoomType READ pendingRoomType WRITE setPendingRoomType NOTIFY toolChanged)
	Q_PROPERTY(QString pendingDeviceType READ pendingDeviceType WRITE setPendingDeviceType NOTIFY toolChanged)
	Q_PROPERTY(QString selectedId READ selectedId WRITE setSelectedId NOTIFY selectionChanged)
	Q_PROPERTY(QVariantMap selectedItem READ selectedItem NOTIFY selectionChanged)
	Q_PROPERTY(QVariantMap layout READ layout NOTIFY documentChanged)
	Q_PROPERTY(QVariantList validationIssues READ validationIssues NOTIFY documentChanged)
	Q_PROPERTY(bool hasDraftRecovery READ hasDraftRecovery NOTIFY draftChanged)
	Q_PROPERTY(QVariantList roomTypeOptions READ roomTypeOptions CONSTANT)
	Q_PROPERTY(QVariantList deviceTypeOptions READ deviceTypeOptions CONSTANT)
	Q_PROPERTY(QString pendingOperation READ pendingOperation NOTIFY pendingChanged)
	Q_PROPERTY(QVariantMap pendingGeometry READ pendingGeometry NOTIFY pendingChanged)

public:
	explicit HouseEditorController(
		HouseLibraryController* libraryController,
		QObject* parent = nullptr
	);

	bool isActive() const;
	QString houseId() const;
	QString houseName() const;
	bool isDirty() const;
	bool canUndo() const;
	bool canRedo() const;
	QString undoDescription() const;
	QString redoDescription() const;
	QString activeTool() const;
	void setActiveTool(const QString& tool);
	QString pendingRoomType() const;
	void setPendingRoomType(const QString& roomType);
	QString pendingDeviceType() const;
	void setPendingDeviceType(const QString& deviceType);
	QString selectedId() const;
	void setSelectedId(const QString& id);
	QVariantMap selectedItem() const;
	QVariantMap layout() const;
	QVariantList validationIssues() const;
	bool hasDraftRecovery() const;
	QVariantList roomTypeOptions() const;
	QVariantList deviceTypeOptions() const;
	QString pendingOperation() const;
	QVariantMap pendingGeometry() const;

	// Session lifecycle
	Q_INVOKABLE QString openHouse(const QString& id);
	Q_INVOKABLE QString openNewHouse(const QString& name);
	Q_INVOKABLE void closeEditor();
	Q_INVOKABLE QString restoreDraft();
	Q_INVOKABLE void discardDraft();
	Q_INVOKABLE QString save();
	Q_INVOKABLE QString renameHouse(const QString& newName);

	// Drawing & editing commands (all go through CommandHistory for undo/redo)
	Q_INVOKABLE QString addRoomRect(
		double x,
		double y,
		double width,
		double depth,
		const QString& name = QString(),
		const QString& roomType = QString()
	);
	Q_INVOKABLE QString addWallSegment(double x1, double y1, double x2, double y2);
	Q_INVOKABLE QString addOpeningAt(const QString& kind, double x, double y);
	Q_INVOKABLE QString addDeviceAt(const QString& deviceType, double x, double y);

	Q_INVOKABLE QString moveItemTo(const QString& id, double x, double y, bool merge = false);
	Q_INVOKABLE QString moveWallEndpoint(const QString& wallId, bool isEnd, double x, double y, bool merge = false);
	Q_INVOKABLE QString slideOpeningTo(const QString& openingId, double x, double y, bool merge = false);
	Q_INVOKABLE QString nudgeSelected(double dx, double dy);
	Q_INVOKABLE QString updateProperty(const QString& id, const QString& key, const QVariant& value);
	Q_INVOKABLE QString duplicateSelected();
	Q_INVOKABLE QString deleteSelected();
	Q_INVOKABLE QString deleteItem(const QString& id);

	// Pending (uncommitted) drafts for every drawing/moving tool. Nothing here
	// touches the undo stack; right-click and Esc both end in
	// cancelPendingOperation(), which aborts the draft in a single place.
	Q_INVOKABLE bool beginRoomDraft(double x, double y);
	Q_INVOKABLE bool updateRoomDraft(double x, double y);
	Q_INVOKABLE QString commitRoomDraft();
	Q_INVOKABLE bool beginWallDraft(double x, double y);
	Q_INVOKABLE bool updateWallDraft(double x, double y, bool freeAngle = false);
	Q_INVOKABLE QString commitWallDraft();
	Q_INVOKABLE QString beginItemDrag(const QString& id, double x, double y);
	Q_INVOKABLE QString beginWallEndpointDrag(const QString& wallId, bool isEnd);
	Q_INVOKABLE QString updateItemDrag(double x, double y);
	Q_INVOKABLE QString commitItemDrag();
	Q_INVOKABLE bool cancelPendingOperation();

	// Undo / redo
	Q_INVOKABLE bool undo();
	Q_INVOKABLE bool redo();

	// Live snapping & validation helpers for EditorCanvas2D
	Q_INVOKABLE QVariantMap snapPoint(double x, double y, double snapRadius = 0.25) const;
	Q_INVOKABLE QVariantMap previewOpeningAt(const QString& kind, double x, double y, const QString& ignoreId = QString()) const;
	Q_INVOKABLE QVariantMap previewDeviceAt(
		const QString& deviceType,
		double x,
		double y,
		const QString& preferredRoomId = QString(),
		double preferredRotation = -1.0
	) const;
	Q_INVOKABLE QString hitTest(double x, double y) const;
	Q_INVOKABLE bool canActivateCurrentHouse() const;

	void setStorageDirectory(const QString& dir);

signals:
	void activeChanged();
	void documentChanged();
	void stateChanged();
	void toolChanged();
	void selectionChanged();
	void draftChanged();
	void statusMessage(const QString& message, bool isError);
	void pendingChanged();

private slots:
	void autosaveDraft();

private:
	QString executeCommand(std::unique_ptr<LayoutCommand> cmd);
	QString nextDefaultRoomName(const QString& roomType) const;
	QString nextDefaultDeviceName(const QString& deviceType) const;
	QString storageDir() const;
	void rebuildCaches();
	void scheduleDraft();
	bool isDragPending() const;
	void applyDragPreview(std::unique_ptr<LayoutItem> preview);
	void placePendingWallDevicesOnWall(const WallItem& wall);
	void discardPendingOperation();
	void clearPendingState();

	HouseLibraryController* m_library = nullptr;
	std::unique_ptr<HouseDocument> m_document;
	CommandHistory m_history;
	QTimer m_draftTimer;
	QString m_storageDir;
	bool m_active = false;
	bool m_hasDraftRecovery = false;
	QString m_activeTool = QStringLiteral("select");
	QString m_pendingRoomType = QStringLiteral("living");
	QString m_pendingDeviceType = QStringLiteral("Light");
	QString m_selectedId;
	QVariantMap m_layoutCache;
	QVariantList m_issuesCache;

	// Pending operation: "" | "room" | "wall" | "move" | "endpoint" | "opening"
	QString m_pendingOperation;
	QString m_pendingItemId;
	bool m_pendingEndpointIsEnd = false;
	std::unique_ptr<LayoutItem> m_pendingOriginal;
	std::unique_ptr<LayoutItem> m_pendingPreview; // last preview applied to the document
	double m_pendingGrabOffsetX = 0.0;
	double m_pendingGrabOffsetY = 0.0;
	// Along-wall offsets of devices attached to the wall being endpoint-dragged.
	// Keeps them moving with the wall and restores their exact spot on undo/cancel.
	std::vector<QString> m_pendingWallDeviceIds;
	std::vector<double> m_pendingWallDeviceOffsets;
	double m_roomDraftStartX = 0.0;
	double m_roomDraftStartY = 0.0;
	double m_roomDraftCurrentX = 0.0;
	double m_roomDraftCurrentY = 0.0;
	double m_wallDraftAnchorX = 0.0;
	double m_wallDraftAnchorY = 0.0;
	double m_wallDraftEndX = 0.0;
	double m_wallDraftEndY = 0.0;
};

#endif // HOUSEEDITORCONTROLLER_H
