#ifndef COMMANDHISTORY_H
#define COMMANDHISTORY_H

#include "LayoutCommand.h"

#include <QString>

#include <memory>
#include <vector>

class HouseDocument;

// Manages undo/redo stacks and dirty state tracking for a HouseDocument.
class CommandHistory
{
public:
	explicit CommandHistory(int maxDepth = 100);

	bool pushAndExecute(
		std::unique_ptr<LayoutCommand> command,
		HouseDocument& doc,
		QString& error
	);
	bool undo(HouseDocument& doc, QString& error);
	bool redo(HouseDocument& doc, QString& error);

	bool canUndo() const;
	bool canRedo() const;
	QString undoDescription() const;
	QString redoDescription() const;

	bool isDirty() const;
	void markClean();
	void clear();

	int undoCount() const;
	int redoCount() const;

private:
	int m_maxDepth = 100;
	int m_cleanIndex = 0; // -1 if clean state was evicted or invalidated
	std::vector<std::unique_ptr<LayoutCommand>> m_undoStack;
	std::vector<std::unique_ptr<LayoutCommand>> m_redoStack;
};

#endif // COMMANDHISTORY_H
