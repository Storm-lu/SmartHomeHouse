#ifndef LOGBOOK_H
#define LOGBOOK_H

#include <QString>
#include <QStringList>

class LogBook
{
public:
    explicit LogBook(const QString& filePath = QString());

    void append(const QString& message);
    const QStringList& entries() const;
    QString filePath() const;

private:
    QString m_filePath;
    QStringList m_entries;
};

#endif // LOGBOOK_H
