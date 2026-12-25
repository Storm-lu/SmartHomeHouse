#include "LayoutCommand.h"

#include "../HouseDocument.h"
#include "../LayoutItem.h"

AddItemCommand::AddItemCommand(std::unique_ptr<LayoutItem> item, const QString& description)
	: m_snapshot(item ? item->clone() : nullptr)
	, m_itemId(item ? item->id() : QString())
	, m_description(description.isEmpty() ? QStringLiteral("添加元素") : description)
{}

bool AddItemCommand::execute(HouseDocument& doc, QString& error)
{
	if (!m_snapshot)
	{
		error = QStringLiteral("无法添加空元素");
		return false;
	}
	if (doc.findItem(m_itemId))
	{
		error = QStringLiteral("元素 ID 已存在：") + m_itemId;
		return false;
	}
	doc.addItem(m_snapshot->clone());
	doc.refreshDerivedGeometry();
	doc.touchUpdatedAt();
	return true;
}

bool AddItemCommand::undo(HouseDocument& doc, QString& error)
{
	auto removed = doc.removeItem(m_itemId);
	if (!removed)
	{
		error = QStringLiteral("未找到要撤销添加的元素：") + m_itemId;
		return false;
	}
	m_snapshot = std::move(removed);
	doc.refreshDerivedGeometry();
	doc.touchUpdatedAt();
	return true;
}

QString AddItemCommand::description() const
{
	return m_description;
}

RemoveItemCommand::RemoveItemCommand(const QString& itemId, const QString& description)
	: m_itemId(itemId.trimmed())
	, m_description(description.isEmpty() ? QStringLiteral("删除元素") : description)
{}

bool RemoveItemCommand::execute(HouseDocument& doc, QString& error)
{
	auto removed = doc.removeItem(m_itemId);
	if (!removed)
	{
		error = QStringLiteral("未找到要删除的元素：") + m_itemId;
		return false;
	}
	m_removed = std::move(removed);
	doc.refreshDerivedGeometry();
	doc.touchUpdatedAt();
	return true;
}

bool RemoveItemCommand::undo(HouseDocument& doc, QString& error)
{
	if (!m_removed)
	{
		error = QStringLiteral("没有可恢复的元素");
		return false;
	}
	doc.addItem(m_removed->clone());
	doc.refreshDerivedGeometry();
	doc.touchUpdatedAt();
	return true;
}

QString RemoveItemCommand::description() const
{
	return m_description;
}

ReplaceItemCommand::ReplaceItemCommand(
	std::unique_ptr<LayoutItem> afterState,
	const QString& description,
	bool allowMerge
)
	: m_itemId(afterState ? afterState->id() : QString())
	, m_after(afterState ? afterState->clone() : nullptr)
	, m_description(description.isEmpty() ? QStringLiteral("修改元素") : description)
	, m_allowMerge(allowMerge)
{}

bool ReplaceItemCommand::execute(HouseDocument& doc, QString& error)
{
	if (!m_after)
	{
		error = QStringLiteral("修改后的元素为空");
		return false;
	}
	LayoutItem* existing = doc.findItem(m_itemId);
	if (!existing)
	{
		error = QStringLiteral("未找到要修改的元素：") + m_itemId;
		return false;
	}
	if (!m_before)
		m_before = existing->clone();

	doc.removeItem(m_itemId);
	doc.addItem(m_after->clone());
	doc.refreshDerivedGeometry();
	doc.touchUpdatedAt();
	return true;
}

bool ReplaceItemCommand::undo(HouseDocument& doc, QString& error)
{
	if (!m_before)
	{
		error = QStringLiteral("没有可撤销的修改快照");
		return false;
	}
	doc.removeItem(m_itemId);
	doc.addItem(m_before->clone());
	doc.refreshDerivedGeometry();
	doc.touchUpdatedAt();
	return true;
}

QString ReplaceItemCommand::description() const
{
	return m_description;
}

bool ReplaceItemCommand::mergeWith(const LayoutCommand& other)
{
	if (!m_allowMerge)
		return false;
	const auto* otherReplace = dynamic_cast<const ReplaceItemCommand*>(&other);
	if (!otherReplace || !otherReplace->m_allowMerge)
		return false;
	if (otherReplace->m_itemId != m_itemId || otherReplace->m_description != m_description)
		return false;
	if (!otherReplace->m_after)
		return false;
	m_after = otherReplace->m_after->clone();
	return true;
}

RenameHouseCommand::RenameHouseCommand(const QString& newName)
	: m_newName(newName.trimmed())
{}

bool RenameHouseCommand::execute(HouseDocument& doc, QString& error)
{
	if (m_newName.isEmpty())
	{
		error = QStringLiteral("房屋名称不能为空");
		return false;
	}
	if (!m_captured)
	{
		m_oldName = doc.name();
		m_captured = true;
	}
	doc.setName(m_newName);
	doc.touchUpdatedAt();
	return true;
}

bool RenameHouseCommand::undo(HouseDocument& doc, QString& error)
{
	Q_UNUSED(error);
	if (m_captured)
	{
		doc.setName(m_oldName);
		doc.touchUpdatedAt();
	}
	return true;
}

QString RenameHouseCommand::description() const
{
	return QStringLiteral("重命名房屋");
}

CompositeCommand::CompositeCommand(const QString& description)
	: m_description(description)
{}

void CompositeCommand::addCommand(std::unique_ptr<LayoutCommand> command)
{
	if (command)
		m_commands.push_back(std::move(command));
}

bool CompositeCommand::isEmpty() const
{
	return m_commands.empty();
}

bool CompositeCommand::execute(HouseDocument& doc, QString& error)
{
	for (size_t i = 0; i < m_commands.size(); ++i)
	{
		if (!m_commands[i]->execute(doc, error))
		{
			QString rollbackError;
			for (size_t j = i; j > 0; --j)
				m_commands[j - 1]->undo(doc, rollbackError);
			return false;
		}
	}
	return true;
}

bool CompositeCommand::undo(HouseDocument& doc, QString& error)
{
	bool allOk = true;
	for (size_t i = m_commands.size(); i > 0; --i)
	{
		QString cmdError;
		if (!m_commands[i - 1]->undo(doc, cmdError))
		{
			if (allOk)
				error = cmdError;
			allOk = false;
		}
	}
	return allOk;
}

QString CompositeCommand::description() const
{
	return m_description;
}
