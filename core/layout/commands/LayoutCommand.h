#ifndef LAYOUTCOMMAND_H
#define LAYOUTCOMMAND_H

#include <QString>
#include <QVariant>

#include <memory>
#include <vector>

class HouseDocument;
class LayoutItem;

// Classic Command pattern base class for undo/redo inside the house editor.
// Avoids QUndoStack because smarthome_core links only Qt6::Core.
class LayoutCommand
{
public:
	virtual ~LayoutCommand() = default;

	virtual bool execute(HouseDocument& doc, QString& error) = 0;
	virtual bool undo(HouseDocument& doc, QString& error) = 0;
	virtual QString description() const = 0;
	virtual bool mergeWith(const LayoutCommand& other) { Q_UNUSED(other); return false; }
};

class AddItemCommand : public LayoutCommand
{
public:
	AddItemCommand(std::unique_ptr<LayoutItem> item, const QString& description = QString());

	bool execute(HouseDocument& doc, QString& error) override;
	bool undo(HouseDocument& doc, QString& error) override;
	QString description() const override;

private:
	std::unique_ptr<LayoutItem> m_snapshot;
	QString m_itemId;
	QString m_description;
};

class RemoveItemCommand : public LayoutCommand
{
public:
	explicit RemoveItemCommand(const QString& itemId, const QString& description = QString());

	bool execute(HouseDocument& doc, QString& error) override;
	bool undo(HouseDocument& doc, QString& error) override;
	QString description() const override;

private:
	QString m_itemId;
	std::unique_ptr<LayoutItem> m_removed;
	QString m_description;
};

class ReplaceItemCommand : public LayoutCommand
{
public:
	ReplaceItemCommand(
		std::unique_ptr<LayoutItem> afterState,
		const QString& description = QString(),
		bool allowMerge = false
	);

	bool execute(HouseDocument& doc, QString& error) override;
	bool undo(HouseDocument& doc, QString& error) override;
	QString description() const override;
	bool mergeWith(const LayoutCommand& other) override;

private:
	QString m_itemId;
	std::unique_ptr<LayoutItem> m_before;
	std::unique_ptr<LayoutItem> m_after;
	QString m_description;
	bool m_allowMerge = false;
	// Wall edits preserve each hosted wall-mounted device's along-wall offset
	// (and therefore restore its exact spot when the wall edit is undone).
	std::vector<QString> m_wallDeviceIds;
	std::vector<double> m_wallDeviceOffsets;
};

class RenameHouseCommand : public LayoutCommand
{
public:
	explicit RenameHouseCommand(const QString& newName);

	bool execute(HouseDocument& doc, QString& error) override;
	bool undo(HouseDocument& doc, QString& error) override;
	QString description() const override;

private:
	QString m_oldName;
	QString m_newName;
	bool m_captured = false;
};

class CompositeCommand : public LayoutCommand
{
public:
	explicit CompositeCommand(const QString& description);

	void addCommand(std::unique_ptr<LayoutCommand> command);
	bool isEmpty() const;

	bool execute(HouseDocument& doc, QString& error) override;
	bool undo(HouseDocument& doc, QString& error) override;
	QString description() const override;

private:
	QString m_description;
	std::vector<std::unique_ptr<LayoutCommand>> m_commands;
};

#endif // LAYOUTCOMMAND_H
