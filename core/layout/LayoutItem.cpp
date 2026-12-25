#include "LayoutItem.h"

#include <QJsonValue>
#include <QRegularExpression>

#include <cmath>

LayoutItem::LayoutItem(const QString& id, const QString& name)
	: m_id(id.trimmed()), m_name(name.trimmed())
{}

QString LayoutItem::id() const
{
	return m_id;
}

void LayoutItem::setId(const QString& id)
{
	m_id = id.trimmed();
}

QString LayoutItem::name() const
{
	return m_name;
}

void LayoutItem::setName(const QString& name)
{
	m_name = name.trimmed();
}

double LayoutItem::x() const
{
	return m_x;
}

double LayoutItem::y() const
{
	return m_y;
}

void LayoutItem::setPosition(double x, double y)
{
	m_x = x;
	m_y = y;
}

double LayoutItem::rotation() const
{
	return m_rotation;
}

void LayoutItem::setRotation(double degrees)
{
	m_rotation = normalizeAngle(degrees);
}

void LayoutItem::translate(double dx, double dy)
{
	m_x += dx;
	m_y += dy;
}

QVariantMap LayoutItem::toVariantMap() const
{
	QVariantMap map;
	map.insert(QStringLiteral("id"), m_id);
	map.insert(QStringLiteral("name"), m_name);
	map.insert(QStringLiteral("itemType"), itemType());
	map.insert(QStringLiteral("x"), m_x);
	map.insert(QStringLiteral("y"), m_y);
	map.insert(QStringLiteral("rotation"), m_rotation);
	return map;
}

bool LayoutItem::applyProperty(const QString& key, const QVariant& value, QString& error)
{
	if (key == QStringLiteral("name"))
	{
		setName(value.toString());
		return true;
	}
	if (key == QStringLiteral("x"))
	{
		double val = 0.0;
		if (!readVariantDouble(value, QStringLiteral("x"), val, error))
			return false;
		setPosition(val, m_y);
		return true;
	}
	if (key == QStringLiteral("y"))
	{
		double val = 0.0;
		if (!readVariantDouble(value, QStringLiteral("y"), val, error))
			return false;
		setPosition(m_x, val);
		return true;
	}
	if (key == QStringLiteral("rotation"))
	{
		double val = 0.0;
		if (!readVariantDouble(value, QStringLiteral("rotation"), val, error))
			return false;
		setRotation(val);
		return true;
	}

	error = QStringLiteral("不支持的属性：") + key;
	return false;
}

bool LayoutItem::readFiniteDouble(
	const QJsonValue& value,
	const QString& fieldName,
	double& out,
	QString& error
)
{
	if (!value.isDouble())
	{
		error = fieldName + QStringLiteral(" 应为数字");
		return false;
	}
	const double number = value.toDouble();
	if (!std::isfinite(number))
	{
		error = fieldName + QStringLiteral(" 数值无效");
		return false;
	}
	out = number;
	return true;
}

bool LayoutItem::readVariantDouble(
	const QVariant& value,
	const QString& fieldName,
	double& out,
	QString& error
)
{
	bool ok = false;
	const double number = value.toDouble(&ok);
	if (!ok || !std::isfinite(number))
	{
		error = fieldName + QStringLiteral(" 应为有效数字");
		return false;
	}
	out = number;
	return true;
}

bool LayoutItem::isValidHexColor(const QString& color)
{
	static const QRegularExpression hexPattern(QStringLiteral("^#[0-9a-fA-F]{6}([0-9a-fA-F]{2})?$"));
	return hexPattern.match(color.trimmed()).hasMatch();
}

double LayoutItem::normalizeAngle(double degrees)
{
	double result = std::fmod(degrees, 360.0);
	if (result < 0.0)
		result += 360.0;
	return result;
}
