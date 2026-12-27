#include "UiFonts.h"

#include <QFont>
#include <QFontDatabase>
#include <QGuiApplication>
#include <QDebug>
#include <QStringList>

namespace {
const QStringList kFontResources = {
	QStringLiteral(":/fonts/GoogleSansFlex.ttf"),
	QStringLiteral(":/fonts/NotoSansSC-Regular.otf"),
	QStringLiteral(":/fonts/NotoSansSC-Medium.otf"),
	QStringLiteral(":/fonts/NotoSansSC-Bold.otf"),
};
}

bool UiFonts::install()
{
	static const bool attempted = [] {
		bool ok = true;
		for (const QString &resource : kFontResources) {
			const int id = QFontDatabase::addApplicationFont(resource);
			if (id < 0) {
				qWarning().noquote() << "UiFonts: failed to load" << resource;
				ok = false;
			} else {
				qInfo().noquote() << "UiFonts: loaded" << resource
								  << QFontDatabase::applicationFontFamilies(id).join(QStringLiteral(", "));
			}
		}

		// QML's font value type only exposes a single family, so the ordered
		// fallback stack is installed on the application default font instead.
		// QML text inherits it and keeps the list when it changes pixelSize/weight.
		QFont uiFont = QGuiApplication::font();
		uiFont.setFamilies({
			QStringLiteral("Google Sans Flex"),
			QStringLiteral("Noto Sans SC"),
			QStringLiteral("Microsoft YaHei UI"),
			QStringLiteral("sans-serif"),
		});
		QGuiApplication::setFont(uiFont);
		return ok;
	}();
	return attempted;
}
