#ifndef LAYOUTVALIDATOR_H
#define LAYOUTVALIDATOR_H

#include "LayoutTypes.h"

#include <QList>
#include <QString>

class HouseDocument;
class OpeningItem;

// Validates a HouseDocument before it can be activated in the main app and
// provides real-time placement checks for the 2D editor.
class LayoutValidator
{
public:
	static QList<ValidationIssue> validate(const HouseDocument& doc);
	static bool canUseHouse(const HouseDocument& doc, QList<ValidationIssue>& issues);

	static QString checkOpeningPlacement(
		const HouseDocument& doc,
		const QString& wallId,
		double offset,
		double width,
		double height,
		double sill,
		const QString& ignoreOpeningId = QString()
	);
	static QString checkDevicePlacement(
		const HouseDocument& doc,
		const QString& deviceType,
		double x,
		double y,
		const QString& attachedToId = QString()
	);
};

#endif // LAYOUTVALIDATOR_H
