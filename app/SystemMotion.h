#pragma once

#include <QtGlobal>

#ifdef Q_OS_WIN
#  ifndef NOMINMAX
#    define NOMINMAX
#  endif
#  include <windows.h>
#endif

// Mirrors the Windows "Animation effects" accessibility preference so QML can
// shorten motion without changing which controls or states are available.
namespace SystemMotion {

inline bool animationsEnabled()
{
#ifdef Q_OS_WIN
    BOOL enabled = TRUE;
    if (SystemParametersInfoW(SPI_GETCLIENTAREAANIMATION, 0, &enabled, 0))
        return enabled != FALSE;
#endif
    return true;
}

} // namespace SystemMotion
