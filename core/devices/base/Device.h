#ifndef DEVICE_H
#define DEVICE_H

#include <QObject>
#include <QString>

class Device : public QObject
{
	Q_OBJECT

    Q_PROPERTY(QString id READ id CONSTANT)
    Q_PROPERTY(QString name READ name WRITE setName NOTIFY nameChanged)
    Q_PROPERTY(bool powered READ powered NOTIFY poweredChanged)
    Q_PROPERTY(bool online READ online WRITE setOnline NOTIFY onlineChanged)
public:
    explicit Device(
		const QString& id,
		const QString& name,
		QObject* parent = nullptr
	);

	virtual ~Device() = default;

	QString id() const;
	QString name() const;
	bool powered() const;
	bool online() const;

	virtual QString deviceType() const = 0;

public slots:
	virtual bool setPowered(bool powered);
	void setName(const QString& name);
	void setOnline(bool online);

signals:
	void nameChanged();
	void poweredChanged();
	void onlineChanged();

private:
	QString m_id;
	QString m_name;
	bool m_powered;
	bool m_online;
};

#endif // DEVICE_H