#include "Scene.h"

#include "../home/Home.h"

#include <QVariantList>

namespace
{
	QString actionValueText(const QVariant& value)
	{
		if (value.typeId() == QMetaType::Bool)
			return value.toBool() ? QStringLiteral("开") : QStringLiteral("关");
		return value.toString();
	}
}

Scene::Scene(const QString& name)
	: m_name(name)
{}

QString Scene::name() const
{
	return m_name;
}

bool Scene::enabled() const
{
	return m_enabled;
}

int Scene::runCount() const
{
	return m_runCount;
}

const QList<SceneAction>& Scene::actions() const
{
	return m_actions;
}

void Scene::setEnabled(bool enabled)
{
	m_enabled = enabled;
}

void Scene::setRunCount(int runCount)
{
	m_runCount = qMax(0, runCount);
}

void Scene::addAction(const QString& deviceId, const QString& key, const QVariant& value)
{
	m_actions.append(SceneAction{ deviceId, key, value });
}

bool Scene::execute(Home& home, QStringList& logEntries, QString& error)
{
	if (!m_enabled)
	{
		error = QStringLiteral("场景不存在或已禁用");
		return false;
	}

	bool allSucceeded = true;
	for (const SceneAction& action : m_actions)
	{
		QString actionError;
		if (home.applyDeviceAction(action.deviceId, action.key, action.value, &actionError))
		{
			logEntries.append(
				QStringLiteral("场景 %1：%2 %3 = %4")
					.arg(m_name, action.deviceId, action.key, actionValueText(action.value))
			);
		}
		else
		{
			logEntries.append(
				QStringLiteral("错误：场景 %1 动作失败：%2 %3 = %4（%5）")
					.arg(m_name, action.deviceId, action.key, actionValueText(action.value), actionError)
			);
			if (allSucceeded)
				error = actionError;
			allSucceeded = false;
		}
	}

	++m_runCount;
	return allSucceeded;
}

QVariantMap Scene::toVariant() const
{
	QVariantList actionList;
	for (const SceneAction& action : m_actions)
	{
		QVariantMap actionMap;
		actionMap.insert(QStringLiteral("device"), action.deviceId);
		actionMap.insert(QStringLiteral("key"), action.key);
		actionMap.insert(QStringLiteral("value"), action.value);
		actionList.append(actionMap);
	}

	QVariantMap sceneMap;
	sceneMap.insert(QStringLiteral("name"), m_name);
	sceneMap.insert(QStringLiteral("enabled"), m_enabled);
	sceneMap.insert(QStringLiteral("runs"), m_runCount);
	sceneMap.insert(QStringLiteral("actions"), actionList);
	return sceneMap;
}
