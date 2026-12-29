#ifndef DEVICE_H
#define DEVICE_H

#include <QObject>
#include <QString>
#include <QVariant>
#include <QVariantList>

class Device : public QObject
{
	Q_OBJECT

    Q_PROPERTY(QString id READ id CONSTANT)
    Q_PROPERTY(QString name READ name WRITE setName NOTIFY nameChanged)
    Q_PROPERTY(QString room READ room NOTIFY roomChanged)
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
	QString room() const;
	bool powered() const;
	bool online() const;

	// Every concrete device must provide its own status text, editable
	// properties and action validation.  The UI never needs a type switch.
	enum class MountingType
	{
		Floor,
		Wall,
		Ceiling,
		Window,
		Door
	};
	Q_ENUM(MountingType)

	virtual QString deviceType() const = 0;
	virtual QString describe() const = 0;
	virtual QVariantList tunableProperties() const = 0;
	virtual bool validateAction(const QString& key, const QVariant& value, QString& error) const = 0;
	virtual bool applyAction(const QString& key, const QVariant& value, QString& error) = 0;
	virtual bool isLightSource() const;
	virtual bool participatesInAllOff() const;
	virtual bool isAlertActive() const;
	virtual QString alertMessage() const;
	virtual MountingType mountingType() const;
	virtual bool defaultPoweredOn() const;

	static QString mountingTypeKey(MountingType mounting);

public slots:
	virtual bool setPowered(bool powered) = 0;
	void setName(const QString& name);
	void setOnline(bool online);

signals:
	void nameChanged();
	void roomChanged();
	void poweredChanged();
	void onlineChanged();

protected:
	bool changePower(bool powered);
	static bool parseOnOff(const QVariant& value, bool& powered);
	static bool readInteger(
		const QVariant& value,
		int minimum,
		int maximum,
		const QString& label,
		int& result,
		QString& error
	);

private:
	friend class Room;
	void setRoom(const QString& room);

	QString m_id;
	QString m_name;
	QString m_room;
	bool m_powered;
	bool m_online;
};

#endif // DEVICE_H
