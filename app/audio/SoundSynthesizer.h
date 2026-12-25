#ifndef SOUNDSYNTHESIZER_H
#define SOUNDSYNTHESIZER_H

#include <QByteArray>
#include <QString>
#include <QStringList>

#include <vector>

// Pure C++/QtCore synthesizer that renders the app's UI sound palette as
// 16-bit mono 44.1 kHz PCM WAV files. Kept free of Qt Multimedia headers so
// synthesis stays decoupled from playback and backend layers.
class SoundSynthesizer
{
public:
    static constexpr int kSampleRate = 44100;
    static constexpr int kFormatVersion = 1;

    static QStringList supportedNames();
    static bool synthesizeByName(const QString& name, const QString& filePath, QString* error = nullptr);
    static bool isValidWavFile(const QString& filePath);
    static QByteArray buildWavData(const std::vector<double>& samples);

private:
    static std::vector<double> renderClick();
    static std::vector<double> renderSwitchOn();
    static std::vector<double> renderSwitchOff();
    static std::vector<double> renderSliderTick();
    static std::vector<double> renderDrawerOpen();
    static std::vector<double> renderDrawerClose();
    static std::vector<double> renderViewSwitch();
    static std::vector<double> renderSceneActivate();
    static std::vector<double> renderSuccess();
    static std::vector<double> renderError();
    static std::vector<double> renderAlarm();
    static std::vector<double> renderStartup();
};

#endif // SOUNDSYNTHESIZER_H
