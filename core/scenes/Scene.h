#ifndef SCENE_H
#define SCENE_H

#include <QList>
#include <QString>
#include <QStringList>
#include <QVariant>
#include <QVariantMap>

class Home;

struct SceneAction
{
    QString deviceId;
    QString key;
    QVariant value;
};

class Scene
{
public:
    explicit Scene(const QString& name = QString());

    QString name() const;
    bool enabled() const;
    int runCount() const;
    const QList<SceneAction>& actions() const;

    void setEnabled(bool enabled);
    void setRunCount(int runCount);
    void addAction(const QString& deviceId, const QString& key, const QVariant& value);

    // Runs every action through Home's polymorphic device interface.  A failed
    // action does not stop the remaining actions; the first error is returned.
    bool execute(Home& home, QStringList& logEntries, QString& error);
    QVariantMap toVariant() const;

private:
    QString m_name;
    bool m_enabled = true;
    int m_runCount = 0;
    QList<SceneAction> m_actions;
};

#endif // SCENE_H
