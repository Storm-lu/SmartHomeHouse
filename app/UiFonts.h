#pragma once

// Registers the bundled UI typefaces and installs the application-wide
// family fallback stack. Call once after QGuiApplication has been created
// and before the first QML engine is loaded.
namespace UiFonts {
bool install();
}
