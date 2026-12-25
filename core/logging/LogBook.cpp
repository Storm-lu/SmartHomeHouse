#include "LogBook.h"

#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QLoggingCategory>

LogBook::LogBook(const QString& filePath)
	: m_filePath(filePath)
{}

void LogBook::append(const QString& message)
{
	const QString line = QDateTime::currentDateTime().toString(QStringLiteral("MM-dd hh:mm:ss"))
		+ QStringLiteral("  ") + message;
	m_entries.prepend(line);
	qInfo().noquote() << line;

	if (m_filePath.isEmpty())
		return;

	const QFileInfo info(m_filePath);
	QDir().mkpath(info.absolutePath());
	QFile file(m_filePath);
	if (!file.open(QIODevice::WriteOnly | QIODevice::Append))
	{
		qWarning().noquote() << QStringLiteral("无法写入操作日志：") << file.errorString();
		return;
	}

	file.write(line.toUtf8());
	file.write("\n");
	file.close();
}

const QStringList& LogBook::entries() const
{
	return m_entries;
}

QString LogBook::filePath() const
{
	return m_filePath;
}
