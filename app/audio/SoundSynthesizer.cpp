#include "SoundSynthesizer.h"

#include <QBuffer>
#include <QDataStream>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QSaveFile>

#include <algorithm>
#include <cmath>
#include <cstdint>

namespace
{
constexpr double kPi = 3.14159265358979323846;
constexpr double kTwoPi = 2.0 * kPi;

// C major pentatonic reference pitches (Hz).
constexpr double kA3 = 220.00;
constexpr double kC4 = 261.63;
constexpr double kE4 = 329.63;
constexpr double kG4 = 392.00;
constexpr double kC5 = 523.25;
constexpr double kE5 = 659.25;
constexpr double kG5 = 783.99;
constexpr double kA5 = 880.00;
constexpr double kC6 = 1046.50;
constexpr double kG6 = 1567.98;

int msToSamples(double ms)
{
    return std::max(1, static_cast<int>(std::llround(ms * SoundSynthesizer::kSampleRate / 1000.0)));
}

// Shared warm timbre across the whole palette: sine foundation with gentle
// triangle color and a subtle second harmonic.
double softTone(double phase, double harmonicWeight = 0.10)
{
    const double s = std::sin(phase);
    const double tri = (2.0 / kPi) * std::asin(s);
    const double h2 = std::sin(2.0 * phase);
    const double sineWeight = 0.90 - harmonicWeight;
    return sineWeight * s + 0.10 * tri + harmonicWeight * h2;
}

void applyEdgeFades(std::vector<double>& samples, double fadeInMs, double fadeOutMs)
{
    const int n = static_cast<int>(samples.size());
    if (n == 0)
        return;

    const int fadeIn = std::min(n / 2, msToSamples(fadeInMs));
    const int fadeOut = std::min(n / 2, msToSamples(fadeOutMs));

    for (int i = 0; i < fadeIn; ++i)
    {
        const double t = static_cast<double>(i) / std::max(1, fadeIn);
        const double gain = 0.5 - 0.5 * std::cos(kPi * t);
        samples[i] *= gain;
    }
    for (int i = 0; i < fadeOut; ++i)
    {
        const double t = static_cast<double>(i) / std::max(1, fadeOut);
        const double gain = 0.5 - 0.5 * std::cos(kPi * t);
        samples[n - 1 - i] *= gain;
    }
}

void normalizeToVolume(std::vector<double>& samples, double targetPeak)
{
    double peak = 0.0;
    for (double s : samples)
        peak = std::max(peak, std::abs(s));

    if (peak <= 1e-9)
        return;

    const double safePeak = std::clamp(targetPeak, 0.0, 0.98);
    const double scale = safePeak / peak;
    for (double& s : samples)
        s *= scale;
}

void mixNote(
    std::vector<double>& buffer,
    double startMs,
    double durationMs,
    double freqStart,
    double freqEnd,
    double gain,
    double attackMs,
    double releaseMs,
    double harmonicWeight = 0.10
)
{
    const int total = static_cast<int>(buffer.size());
    const int startIdx = msToSamples(startMs);
    const int len = msToSamples(durationMs);
    const int attack = std::min(len / 2, msToSamples(attackMs));
    const int release = std::min(len / 2, msToSamples(releaseMs));

    double phase = 0.0;
    for (int i = 0; i < len; ++i)
    {
        const int idx = startIdx + i;
        if (idx >= total)
            break;

        const double t = static_cast<double>(i) / std::max(1, len - 1);
        const double freq = freqStart + (freqEnd - freqStart) * t;
        phase += kTwoPi * freq / SoundSynthesizer::kSampleRate;

        double env = 1.0;
        if (i < attack)
        {
            const double a = static_cast<double>(i) / std::max(1, attack);
            env = 0.5 - 0.5 * std::cos(kPi * a);
        }
        else if (i >= len - release)
        {
            const double r = static_cast<double>(len - 1 - i) / std::max(1, release);
            env = 0.5 - 0.5 * std::cos(kPi * r);
        }

        // Gentle natural decay inside the note body.
        const double decay = std::exp(-2.2 * t);
        buffer[idx] += gain * env * (0.45 + 0.55 * decay) * softTone(phase, harmonicWeight);
    }
}

// Deterministic xorshift32 noise generator for soft breath/whoosh textures.
double nextNoise(std::uint32_t& state)
{
    state ^= state << 13;
    state ^= state >> 17;
    state ^= state << 5;
    return (static_cast<double>(state) / static_cast<double>(UINT32_MAX)) * 2.0 - 1.0;
}

void mixFilteredNoiseSweep(
    std::vector<double>& buffer,
    double cutoffStartHz,
    double cutoffEndHz,
    double gain,
    std::uint32_t seed
)
{
    const int n = static_cast<int>(buffer.size());
    std::uint32_t rng = seed;
    double low = 0.0;
    double band = 0.0;

    for (int i = 0; i < n; ++i)
    {
        const double t = static_cast<double>(i) / std::max(1, n - 1);
        const double cutoff = cutoffStartHz + (cutoffEndHz - cutoffStartHz) * t;
        const double f = std::clamp(2.0 * std::sin(kPi * cutoff / SoundSynthesizer::kSampleRate), 0.01, 0.75);
        const double q = 0.65;

        const double input = nextNoise(rng);
        const double high = input - low - q * band;
        band += f * high;
        low += f * band;

        const double env = std::sin(kPi * t);
        buffer[i] += gain * env * env * band;
    }
}
} // namespace

QStringList SoundSynthesizer::supportedNames()
{
    return {
        QStringLiteral("click"),
        QStringLiteral("switch_on"),
        QStringLiteral("switch_off"),
        QStringLiteral("slider_tick"),
        QStringLiteral("drawer_open"),
        QStringLiteral("drawer_close"),
        QStringLiteral("view_switch"),
        QStringLiteral("scene_activate"),
        QStringLiteral("success"),
        QStringLiteral("error"),
        QStringLiteral("alarm"),
        QStringLiteral("startup")
    };
}

bool SoundSynthesizer::isValidWavFile(const QString& filePath)
{
    QFile file(filePath);
    if (!file.exists() || file.size() <= 44 || !file.open(QIODevice::ReadOnly))
        return false;

    const QByteArray header = file.read(12);
    return header.size() == 12
        && header.mid(0, 4) == "RIFF"
        && header.mid(8, 4) == "WAVE";
}

QByteArray SoundSynthesizer::buildWavData(const std::vector<double>& samples)
{
    const std::uint16_t numChannels = 1;
    const std::uint16_t bitsPerSample = 16;
    const std::uint32_t sampleRate = static_cast<std::uint32_t>(kSampleRate);
    const std::uint16_t blockAlign = numChannels * (bitsPerSample / 8);
    const std::uint32_t byteRate = sampleRate * blockAlign;
    const std::uint32_t dataSize = static_cast<std::uint32_t>(samples.size()) * blockAlign;
    const std::uint32_t riffSize = 36 + dataSize;

    QByteArray bytes;
    bytes.reserve(static_cast<qsizetype>(44 + dataSize));
    QBuffer buffer(&bytes);
    buffer.open(QIODevice::WriteOnly);

    QDataStream out(&buffer);
    out.setByteOrder(QDataStream::LittleEndian);

    out.writeRawData("RIFF", 4);
    out << riffSize;
    out.writeRawData("WAVE", 4);

    out.writeRawData("fmt ", 4);
    out << std::uint32_t(16); // PCM subchunk size
    out << std::uint16_t(1);  // Audio format: PCM
    out << numChannels;
    out << sampleRate;
    out << byteRate;
    out << blockAlign;
    out << bitsPerSample;

    out.writeRawData("data", 4);
    out << dataSize;

    for (double s : samples)
    {
        const double clamped = std::clamp(s, -1.0, 1.0);
        const auto pcm = static_cast<std::int16_t>(std::llround(clamped * 32767.0));
        out << pcm;
    }

    buffer.close();
    return bytes;
}

bool SoundSynthesizer::synthesizeByName(const QString& name, const QString& filePath, QString* error)
{
    std::vector<double> samples;
    if (name == QStringLiteral("click"))
        samples = renderClick();
    else if (name == QStringLiteral("switch_on"))
        samples = renderSwitchOn();
    else if (name == QStringLiteral("switch_off"))
        samples = renderSwitchOff();
    else if (name == QStringLiteral("slider_tick"))
        samples = renderSliderTick();
    else if (name == QStringLiteral("drawer_open"))
        samples = renderDrawerOpen();
    else if (name == QStringLiteral("drawer_close"))
        samples = renderDrawerClose();
    else if (name == QStringLiteral("view_switch"))
        samples = renderViewSwitch();
    else if (name == QStringLiteral("scene_activate"))
        samples = renderSceneActivate();
    else if (name == QStringLiteral("success"))
        samples = renderSuccess();
    else if (name == QStringLiteral("error"))
        samples = renderError();
    else if (name == QStringLiteral("alarm"))
        samples = renderAlarm();
    else if (name == QStringLiteral("startup"))
        samples = renderStartup();
    else
    {
        if (error)
            *error = QStringLiteral("Unknown sound preset: ") + name;
        return false;
    }

    const QFileInfo info(filePath);
    if (!QDir().mkpath(info.absolutePath()))
    {
        if (error)
            *error = QStringLiteral("Cannot create sound cache directory: ") + info.absolutePath();
        return false;
    }

    const QByteArray wav = buildWavData(samples);
    QSaveFile file(filePath);
    if (!file.open(QIODevice::WriteOnly))
    {
        if (error)
            *error = QStringLiteral("Cannot open sound file for writing: ") + filePath;
        return false;
    }
    if (file.write(wav) != wav.size() || !file.commit())
    {
        if (error)
            *error = QStringLiteral("Failed to write sound file: ") + filePath;
        return false;
    }
    return true;
}

std::vector<double> SoundSynthesizer::renderClick()
{
    std::vector<double> out(msToSamples(40.0), 0.0);
    mixNote(out, 0.0, 40.0, kC6 * 1.03, kC6, 1.0, 3.0, 26.0, 0.08);
    applyEdgeFades(out, 3.0, 6.0);
    normalizeToVolume(out, 0.35);
    return out;
}

std::vector<double> SoundSynthesizer::renderSwitchOn()
{
    std::vector<double> out(msToSamples(120.0), 0.0);
    mixNote(out, 0.0, 72.0, kE5, kE5 * 1.02, 0.78, 5.0, 34.0, 0.10);
    mixNote(out, 45.0, 75.0, kA5 * 0.98, kA5, 1.0, 6.0, 42.0, 0.10);
    applyEdgeFades(out, 4.0, 10.0);
    normalizeToVolume(out, 0.45);
    return out;
}

std::vector<double> SoundSynthesizer::renderSwitchOff()
{
    std::vector<double> out(msToSamples(120.0), 0.0);
    mixNote(out, 0.0, 72.0, kA5, kA5 * 0.98, 0.90, 5.0, 34.0, 0.10);
    mixNote(out, 45.0, 75.0, kE5 * 1.02, kE5, 0.85, 6.0, 42.0, 0.09);
    applyEdgeFades(out, 4.0, 10.0);
    normalizeToVolume(out, 0.45);
    return out;
}

std::vector<double> SoundSynthesizer::renderSliderTick()
{
    std::vector<double> out(msToSamples(20.0), 0.0);
    mixNote(out, 0.0, 20.0, kG6, kG6 * 0.985, 1.0, 2.0, 13.0, 0.04);
    applyEdgeFades(out, 2.0, 4.0);
    normalizeToVolume(out, 0.20);
    return out;
}

std::vector<double> SoundSynthesizer::renderDrawerOpen()
{
    std::vector<double> out(msToSamples(250.0), 0.0);
    mixNote(out, 0.0, 250.0, kC5, kG5, 0.58, 40.0, 90.0, 0.08);
    mixFilteredNoiseSweep(out, 360.0, 1700.0, 0.52, 0xA1B2C3D4u);
    applyEdgeFades(out, 12.0, 24.0);
    normalizeToVolume(out, 0.40);
    return out;
}

std::vector<double> SoundSynthesizer::renderDrawerClose()
{
    std::vector<double> out(msToSamples(200.0), 0.0);
    mixNote(out, 0.0, 200.0, kG5, kC5, 0.56, 22.0, 82.0, 0.08);
    mixFilteredNoiseSweep(out, 1550.0, 340.0, 0.50, 0xD4C3B2A1u);
    applyEdgeFades(out, 10.0, 22.0);
    normalizeToVolume(out, 0.40);
    return out;
}

std::vector<double> SoundSynthesizer::renderViewSwitch()
{
    std::vector<double> out(msToSamples(300.0), 0.0);
    mixFilteredNoiseSweep(out, 420.0, 2100.0, 0.72, 0x51F02B77u);
    mixNote(out, 0.0, 300.0, kC5, kG5, 0.22, 65.0, 140.0, 0.05);
    applyEdgeFades(out, 18.0, 36.0);
    normalizeToVolume(out, 0.35);
    return out;
}

std::vector<double> SoundSynthesizer::renderSceneActivate()
{
    std::vector<double> out(msToSamples(450.0), 0.0);
    mixNote(out, 0.0, 240.0, kC5, kC5, 0.75, 10.0, 150.0, 0.10);
    mixNote(out, 95.0, 260.0, kE5, kE5, 0.85, 10.0, 165.0, 0.10);
    mixNote(out, 190.0, 260.0, kG5, kG5, 1.00, 10.0, 180.0, 0.12);
    applyEdgeFades(out, 6.0, 32.0);
    normalizeToVolume(out, 0.55);
    return out;
}

std::vector<double> SoundSynthesizer::renderSuccess()
{
    std::vector<double> out(msToSamples(250.0), 0.0);
    mixNote(out, 0.0, 125.0, kG5, kG5, 0.78, 6.0, 62.0, 0.10);
    mixNote(out, 85.0, 165.0, kC6, kC6, 1.00, 6.0, 110.0, 0.11);
    applyEdgeFades(out, 5.0, 18.0);
    normalizeToVolume(out, 0.50);
    return out;
}

std::vector<double> SoundSynthesizer::renderError()
{
    std::vector<double> out(msToSamples(250.0), 0.0);
    // Two muted low pulses near A3 with a brief gap between them.
    mixNote(out, 0.0, 95.0, kA3 * 1.02, kA3 * 0.98, 0.95, 8.0, 42.0, 0.06);
    mixNote(out, 130.0, 115.0, kA3 * 0.98, kA3 * 0.92, 1.00, 8.0, 56.0, 0.06);
    applyEdgeFades(out, 5.0, 14.0);
    normalizeToVolume(out, 0.60);
    return out;
}

std::vector<double> SoundSynthesizer::renderAlarm()
{
    // Exactly 1 s loop alternating E5 and A5 in C major pentatonic.
    std::vector<double> out(msToSamples(1000.0), 0.0);
    mixNote(out, 20.0, 400.0, kE5, kE5, 0.92, 18.0, 40.0, 0.10);
    mixNote(out, 520.0, 400.0, kA5, kA5, 1.00, 18.0, 40.0, 0.10);
    applyEdgeFades(out, 10.0, 10.0);
    normalizeToVolume(out, 0.90);
    return out;
}

std::vector<double> SoundSynthesizer::renderStartup()
{
    // Warm C major chord swell (~1.5 s) with subtle shimmer.
    std::vector<double> out(msToSamples(1500.0), 0.0);
    mixNote(out, 0.0, 1500.0, kC4, kC4, 0.62, 320.0, 580.0, 0.09);
    mixNote(out, 40.0, 1460.0, kE4, kE4, 0.48, 340.0, 560.0, 0.08);
    mixNote(out, 80.0, 1420.0, kG4, kG4, 0.46, 360.0, 540.0, 0.08);
    mixNote(out, 150.0, 1350.0, kC5, kC5, 0.42, 380.0, 520.0, 0.07);
    mixNote(out, 280.0, 1220.0, kG5, kG5, 0.20, 420.0, 520.0, 0.04);
    applyEdgeFades(out, 24.0, 80.0);
    normalizeToVolume(out, 0.55);
    return out;
}
