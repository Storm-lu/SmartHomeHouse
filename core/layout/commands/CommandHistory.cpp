#include "CommandHistory.h"

#include <QtGlobal>

CommandHistory::CommandHistory(int maxDepth)
	: m_maxDepth(qMax(10, maxDepth))
{}

bool CommandHistory::pushAndExecute(
	std::unique_ptr<LayoutCommand> command,
	HouseDocument& doc,
	QString& error
)
{
	if (!command)
	{
		error = QStringLiteral("空命令无法执行");
		return false;
	}
	if (!command->execute(doc, error))
		return false;

	const int currentIndex = static_cast<int>(m_undoStack.size());
	if (m_cleanIndex > currentIndex)
		m_cleanIndex = -1;

	m_redoStack.clear();

	if (!m_undoStack.empty() && m_cleanIndex != currentIndex)
	{
		if (m_undoStack.back()->mergeWith(*command))
			return true;
	}

	m_undoStack.push_back(std::move(command));
	if (static_cast<int>(m_undoStack.size()) > m_maxDepth)
	{
		m_undoStack.erase(m_undoStack.begin());
		if (m_cleanIndex > 0)
			--m_cleanIndex;
		else
			m_cleanIndex = -1;
	}
	return true;
}

bool CommandHistory::undo(HouseDocument& doc, QString& error)
{
	if (m_undoStack.empty())
	{
		error = QStringLiteral("没有可撤销的操作");
		return false;
	}

	auto cmd = std::move(m_undoStack.back());
	m_undoStack.pop_back();
	if (!cmd->undo(doc, error))
	{
		m_undoStack.push_back(std::move(cmd));
		return false;
	}
	m_redoStack.push_back(std::move(cmd));
	return true;
}

bool CommandHistory::redo(HouseDocument& doc, QString& error)
{
	if (m_redoStack.empty())
	{
		error = QStringLiteral("没有可重做的操作");
		return false;
	}

	auto cmd = std::move(m_redoStack.back());
	m_redoStack.pop_back();
	if (!cmd->execute(doc, error))
	{
		m_redoStack.push_back(std::move(cmd));
		return false;
	}
	m_undoStack.push_back(std::move(cmd));
	return true;
}

bool CommandHistory::canUndo() const
{
	return !m_undoStack.empty();
}

bool CommandHistory::canRedo() const
{
	return !m_redoStack.empty();
}

QString CommandHistory::undoDescription() const
{
	return m_undoStack.empty() ? QString() : m_undoStack.back()->description();
}

QString CommandHistory::redoDescription() const
{
	return m_redoStack.empty() ? QString() : m_redoStack.back()->description();
}

bool CommandHistory::isDirty() const
{
	return static_cast<int>(m_undoStack.size()) != m_cleanIndex;
}

void CommandHistory::markClean()
{
	m_cleanIndex = static_cast<int>(m_undoStack.size());
}

void CommandHistory::clear()
{
	m_undoStack.clear();
	m_redoStack.clear();
	m_cleanIndex = 0;
}

int CommandHistory::undoCount() const
{
	return static_cast<int>(m_undoStack.size());
}

int CommandHistory::redoCount() const
{
	return static_cast<int>(m_redoStack.size());
}
