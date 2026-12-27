// Star Fight – Soundeffekte (UI, Ereignisse, Waffen, Treffer, Explosionen, Gegner).
// Alle Klänge werden vollständig prozedural aus Oszillatoren, Rauschen, Filtern,
// Hüllkurven und Hall erzeugt. Keine Beispieldateien, keine externen Quellen.
using System;
using System.Collections.Generic;

namespace AudioSynth
{
    public static class Sfx
    {
        const double SR = Dsp.SR;

        // ------------------------------------------------------------------ Helfer

        static double[] Finish(double[] d, double peak)
        {
            Dsp.FadeEdges(d, 0.0015, Math.Min(0.03, d.Length / SR * 0.25));
            Dsp.Normalize(d, peak);
            return d;
        }

        static double[] Mix(double dur, params double[][] layers)
        {
            var o = Dsp.Buf(dur);
            foreach (var l in layers) Dsp.AddAt(o, l, 1.0, 0);
            return o;
        }

        static double[] Gain(double[] d, double g)
        {
            var o = new double[d.Length];
            for (int i = 0; i < d.Length; i++) o[i] = d[i] * g;
            return o;
        }

        static double[] Shift(double[] d, double sec)
        {
            var o = new double[d.Length + (int)(sec * SR)];
            Array.Copy(d, 0, o, (int)(sec * SR), d.Length);
            return o;
        }

        static double[] NoiseBurst(double dur, double tau, double attack, bool pink, Random rng)
        {
            int n = (int)(dur * SR);
            var d = pink ? Dsp.Pink(n, rng) : Dsp.White(n, rng);
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double env = (attack > 0 ? Math.Min(1.0, t / attack) : 1.0) * (tau > 0 ? Math.Exp(-t / tau) : 1.0);
                d[i] *= env;
            }
            return d;
        }

        static double[] Bell(double dur, double freq, double tau, double attack, double[] partialGains)
        {
            int n = (int)(dur * SR);
            var d = new double[n];
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double env = (attack > 0 ? Math.Min(1.0, t / attack) : 1.0);
                double v = 0.0;
                for (int p = 0; p < partialGains.Length; p++)
                {
                    if (partialGains[p] == 0) continue;
                    double f = freq * (p + 1);
                    if (f > SR * 0.45) continue;
                    v += Math.Sin(Dsp.TWO_PI * f * t) * partialGains[p] * Math.Exp(-t / Math.Max(0.005, tau / (1.0 + 0.45 * p)));
                }
                d[i] = v * env;
            }
            return d;
        }

        static double[] ToneSweep(double dur, double f0, double f1, double curve, double attack, double tau, double startPhase, int shape)
        {
            int n = (int)(dur * SR);
            var d = new double[n];
            double ph = startPhase;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double k = Math.Pow(Dsp.Clamp(t / dur, 0, 1), curve);
                double f = f0 * Math.Pow(f1 / f0, k);
                ph += f / SR;
                double env = (attack > 0 ? Math.Min(1.0, t / attack) : 1.0) * (tau > 0 ? Math.Exp(-t / tau) : 1.0);
                double s;
                if (shape == 0) s = Math.Sin(Dsp.TWO_PI * ph);
                else if (shape == 1) s = Dsp.Saw(ph);
                else if (shape == 2) s = Dsp.Tri(ph);
                else s = Dsp.Square(ph);
                d[i] = s * env;
            }
            return d;
        }

        /// <summary>Inharmonische Metallresonanz (Schlagwerk, Panzerplatte, Maschine).</summary>
        static double[] MetalClang(double dur, double baseFreq, double tau, double bright, Random rng)
        {
            int n = (int)(dur * SR);
            var d = new double[n];
            double[] ratios = { 1.0, 1.59, 2.14, 2.83, 3.47, 4.31, 5.18, 6.42, 7.71 };
            double[] amps = new double[ratios.Length];
            var phases = new double[ratios.Length];
            for (int i = 0; i < ratios.Length; i++)
            {
                amps[i] = (0.35 + 0.65 * rng.NextDouble()) / (1.0 + i * (1.0 - bright * 0.55));
                phases[i] = rng.NextDouble() * 2.0;
            }
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double v = 0.0;
                for (int p = 0; p < ratios.Length; p++)
                {
                    double f = baseFreq * ratios[p];
                    if (f > SR * 0.42) continue;
                    double tt = tau / (1.0 + 0.28 * p);
                    v += Math.Sin(Dsp.TWO_PI * f * t + phases[p] * Dsp.TWO_PI) * amps[p] * Math.Exp(-t / tt);
                }
                double attack = Math.Min(1.0, t / 0.002);
                d[i] = v * attack;
            }
            return d;
        }

        // =================================================================== UI

        public static double[] UiHover(Random rng)
        {
            var a = ToneSweep(0.07, 1380, 1500, 0.5, 0.004, 0.022, 0, 0);
            var b = Gain(ToneSweep(0.07, 2760, 3000, 0.5, 0.004, 0.012, 0, 0), 0.22);
            var t = Gain(NoiseBurst(0.02, 0.004, 0.001, false, rng), 0.25);
            Dsp.Filter(t, Dsp.HighPass(4500, 0.8));
            return Finish(Mix(0.07, a, b, t), 0.82);
        }

        public static double[] UiClick(Random rng)
        {
            var a = ToneSweep(0.09, 920, 640, 0.6, 0.002, 0.024, 0, 0);
            var b = Gain(ToneSweep(0.09, 1840, 1280, 0.6, 0.002, 0.014, 0, 0), 0.3);
            var tick = Gain(NoiseBurst(0.03, 0.005, 0.0008, false, rng), 0.55);
            Dsp.Filter(tick, Dsp.HighPass(2200, 0.9));
            var low = Gain(ToneSweep(0.06, 190, 140, 0.5, 0.002, 0.016, 0, 0), 0.35);
            return Finish(Mix(0.09, a, b, tick, low), 0.86);
        }

        public static double[] UiConfirm(Random rng)
        {
            var n1 = Bell(0.26, 1046.5, 0.085, 0.003, new double[] { 1.0, 0.35, 0.18, 0.08 });
            var n2 = Shift(Bell(0.26, 1568.0, 0.10, 0.003, new double[] { 1.0, 0.3, 0.16, 0.07 }), 0.075);
            var body = Dsp.ReverbMono(Mix(0.32, n1, n2), 0.35, 0.35, 0.22, 0.9);
            return Finish(body, 0.85);
        }

        public static double[] UiBack(Random rng)
        {
            var n1 = Bell(0.22, 784.0, 0.07, 0.003, new double[] { 1.0, 0.28, 0.12 });
            var n2 = Shift(Bell(0.24, 587.3, 0.09, 0.003, new double[] { 1.0, 0.25, 0.1 }), 0.07);
            return Finish(Dsp.ReverbMono(Mix(0.30, n1, n2), 0.3, 0.4, 0.16, 0.92), 0.82);
        }

        public static double[] UiOpen(Random rng)
        {
            var w = NoiseBurst(0.42, 0.11, 0.07, true, rng);
            Dsp.SweepBandPass(w, 380, 2400, 1.1, 0.7);
            var tone = Dsp.Buf(0.42);
            for (int i = 0; i < tone.Length; i++)
            {
                double t = (double)i / SR;
                double k = Dsp.Smooth(t / 0.3);
                double f = 196.0 * Math.Pow(1.5, k);
                tone[i] = (Math.Sin(Dsp.TWO_PI * 196.0 * t) * 0.6 + Math.Sin(Dsp.TWO_PI * f * 1.5 * t) * 0.35) * Math.Min(1.0, t / 0.05) * Math.Exp(-t / 0.2);
            }
            return Finish(Dsp.ReverbMono(Mix(0.42, Gain(w, 0.8), Gain(tone, 0.5)), 0.4, 0.3, 0.2, 0.9), 0.84);
        }

        public static double[] UiClose(Random rng)
        {
            var w = NoiseBurst(0.34, 0.09, 0.04, true, rng);
            Dsp.SweepBandPass(w, 2100, 320, 1.1, 0.6);
            var tone = ToneSweep(0.34, 420, 180, 0.6, 0.01, 0.09, 0, 2);
            return Finish(Dsp.ReverbMono(Mix(0.34, Gain(w, 0.8), Gain(tone, 0.55)), 0.3, 0.4, 0.14, 0.92), 0.82);
        }

        public static double[] UiSettingsOpen(Random rng)
        {
            var w = NoiseBurst(0.4, 0.10, 0.05, true, rng);
            Dsp.SweepBandPass(w, 500, 2000, 1.4, 0.6);
            var a = Bell(0.24, 659.3, 0.07, 0.004, new double[] { 1.0, 0.3, 0.15 });
            var b = Shift(Bell(0.26, 987.8, 0.085, 0.004, new double[] { 1.0, 0.3, 0.14 }), 0.085);
            var c = Shift(Bell(0.26, 1318.5, 0.09, 0.004, new double[] { 1.0, 0.22 }), 0.16);
            return Finish(Dsp.ReverbMono(Mix(0.5, Gain(w, 0.55), a, b, c), 0.4, 0.3, 0.22, 0.9), 0.85);
        }

        public static double[] UiToggle(Random rng)
        {
            var tick = Gain(NoiseBurst(0.05, 0.006, 0.0008, false, rng), 0.5);
            Dsp.Filter(tick, Dsp.HighPass(1800, 0.9));
            var p1 = ToneSweep(0.09, 740, 880, 0.4, 0.002, 0.022, 0, 2);
            var p2 = Gain(ToneSweep(0.09, 1480, 1760, 0.4, 0.002, 0.014, 0, 0), 0.3);
            return Finish(Mix(0.12, p1, p2, tick), 0.84);
        }

        public static double[] UiSlider(Random rng)
        {
            var a = ToneSweep(0.045, 2500, 2300, 0.5, 0.0015, 0.008, 0, 0);
            var b = Gain(NoiseBurst(0.02, 0.003, 0.0006, false, rng), 0.3);
            Dsp.Filter(b, Dsp.HighPass(3500, 0.8));
            return Finish(Mix(0.045, a, b), 0.7);
        }

        public static double[] UiDropdown(Random rng)
        {
            var a = ToneSweep(0.14, 520, 760, 0.5, 0.004, 0.04, 0, 2);
            var b = Gain(NoiseBurst(0.08, 0.02, 0.004, true, rng), 0.4);
            Dsp.Filter(b, Dsp.BandPass(1600, 1.2));
            var tick = Gain(NoiseBurst(0.02, 0.004, 0.0008, false, rng), 0.3);
            Dsp.Filter(tick, Dsp.HighPass(2500, 0.8));
            return Finish(Mix(0.18, a, b, tick), 0.8);
        }

        public static double[] UiError(Random rng)
        {
            int n = (int)(0.36 * SR);
            var d = new double[n];
            double ph1 = 0, ph2 = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double env = (t < 0.15) ? Dsp.Adsr(t, 0.006, 0.09, 0.7, 0.03, 0.15) : Dsp.Adsr(t - 0.15, 0.006, 0.09, 0.7, 0.06, 0.13);
                double f = t < 0.15 ? 233.0 : 207.7;
                ph1 += f / SR; ph2 += (f * 1.5) / SR;
                double v = Dsp.Tri(ph1) * 0.75 + Math.Sin(Dsp.TWO_PI * ph2) * 0.25;
                d[i] = v * env;
            }
            Dsp.Filter(d, Dsp.LowPass(1400, 0.9));
            Dsp.Filter(d, Dsp.HighPass(120, 0.8));
            return Finish(Dsp.ReverbMono(d, 0.3, 0.5, 0.1, 0.95), 0.82);
        }

        public static double[] UiDialog(Random rng)
        {
            var a = Bell(0.34, 523.3, 0.10, 0.004, new double[] { 1.0, 0.4, 0.22, 0.1 });
            var b = Shift(Bell(0.34, 784.0, 0.11, 0.004, new double[] { 1.0, 0.35, 0.2, 0.08 }), 0.03);
            return Finish(Dsp.ReverbMono(Mix(0.36, a, b), 0.4, 0.3, 0.22, 0.9), 0.84);
        }

        public static double[] UiSelect(Random rng)
        {
            var a = Bell(0.18, 987.8, 0.05, 0.002, new double[] { 1.0, 0.42, 0.2, 0.09 });
            var t = Gain(NoiseBurst(0.02, 0.003, 0.0005, false, rng), 0.4);
            Dsp.Filter(t, Dsp.HighPass(2600, 0.8));
            return Finish(Mix(0.18, a, t), 0.84);
        }

        public static double[] UiStart(Random rng)
        {
            var w = NoiseBurst(0.9, 0.3, 0.25, true, rng);
            Dsp.SweepBandPass(w, 250, 3200, 1.2, 0.9);
            var boom = ToneSweep(0.9, 115, 42, 0.5, 0.004, 0.22, 0, 0);
            var chord = Dsp.Buf(0.92);
            double[] notes = { 146.83, 220.0, 293.66, 440.0, 587.33 };
            foreach (double f in notes)
            {
                for (int i = 0; i < chord.Length; i++)
                {
                    double t = (double)i / SR;
                    double env = Math.Min(1.0, t / 0.22) * Math.Exp(-Math.Max(0, t - 0.25) / 0.3);
                    double vib = 1.0 + 0.003 * Math.Sin(Dsp.TWO_PI * 5.0 * t);
                    chord[i] += (Math.Sin(Dsp.TWO_PI * f * t * vib) + 0.3 * Math.Sin(Dsp.TWO_PI * f * 2.0 * t)) * env * 0.22;
                }
            }
            return Finish(Dsp.ReverbMono(Mix(0.92, Gain(w, 0.7), Gain(boom, 0.8), chord), 0.5, 0.3, 0.25, 0.9), 0.9);
        }

        public static double[] UiQuit(Random rng)
        {
            var w = NoiseBurst(0.6, 0.2, 0.08, true, rng);
            Dsp.SweepBandPass(w, 1600, 200, 1.0, 0.7);
            var t = ToneSweep(0.6, 420, 90, 0.7, 0.01, 0.22, 0, 2);
            return Finish(Dsp.ReverbMono(Mix(0.6, Gain(w, 0.6), Gain(t, 0.7)), 0.45, 0.4, 0.2, 0.9), 0.82);
        }

        public static double[] UiPause(Random rng)
        {
            var a = Bell(0.34, 220.0, 0.09, 0.004, new double[] { 1.0, 0.5, 0.25, 0.1 });
            var b = Shift(Bell(0.34, 164.8, 0.12, 0.004, new double[] { 1.0, 0.45, 0.2 }), 0.09);
            var t = Gain(NoiseBurst(0.06, 0.015, 0.002, true, rng), 0.4);
            Dsp.Filter(t, Dsp.LowPass(900, 0.8));
            return Finish(Dsp.ReverbMono(Mix(0.36, a, b, t), 0.35, 0.4, 0.16, 0.92), 0.82);
        }

        public static double[] UiResume(Random rng)
        {
            var b = Bell(0.3, 164.8, 0.07, 0.004, new double[] { 1.0, 0.4, 0.2 });
            var a = Shift(Bell(0.32, 246.9, 0.09, 0.004, new double[] { 1.0, 0.45, 0.2 }), 0.075);
            var t = Gain(NoiseBurst(0.08, 0.03, 0.02, true, rng), 0.4);
            Dsp.SweepBandPass(t, 500, 1600, 1.0, 0.7);
            return Finish(Dsp.ReverbMono(Mix(0.34, a, b, t), 0.35, 0.4, 0.16, 0.92), 0.82);
        }

        public static double[] UiRestart(Random rng)
        {
            var rise = NoiseBurst(0.48, 0.25, 0.3, true, rng);
            Dsp.SweepBandPass(rise, 300, 2600, 1.2, 1.2);
            var tone = Dsp.Buf(0.5);
            for (int i = 0; i < tone.Length; i++)
            {
                double t = (double)i / SR;
                double k = Dsp.Clamp(t / 0.32, 0, 1);
                double f = 196.0 * Math.Pow(3.0, k);
                double env = k < 1.0 ? k * k : Math.Exp(-(t - 0.32) / 0.05);
                tone[i] = (Math.Sin(Dsp.TWO_PI * f * t * 0.25) * 0.6 + Math.Sin(Dsp.TWO_PI * f * 0.5 * t * 0.25) * 0.3) * env;
            }
            var hit = Shift(ToneSweep(0.3, 130, 50, 0.5, 0.002, 0.08, 0, 0), 0.3);
            return Finish(Dsp.ReverbMono(Mix(0.62, Gain(rise, 0.6), Gain(tone, 0.6), Gain(hit, 0.7)), 0.4, 0.3, 0.2, 0.9), 0.86);
        }

        public static double[] UiTest(Random rng)
        {
            double[] notes = { 523.25, 659.25, 783.99, 1046.5 };
            var buf = Dsp.Buf(1.0);
            for (int i = 0; i < notes.Length; i++)
            {
                var note = Bell(0.75, notes[i], 0.20, 0.006, new double[] { 1.0, 0.35, 0.2, 0.09, 0.04 });
                Dsp.Add(buf, note, 0.75, 0.085 * i);
            }
            var w = NoiseBurst(0.5, 0.2, 0.15, true, rng);
            Dsp.SweepBandPass(w, 800, 3600, 1.4, 0.8);
            Dsp.Add(buf, w, 0.2, 0.0);
            return Finish(Dsp.ReverbMono(buf, 0.5, 0.3, 0.26, 0.88), 0.85);
        }

        public static double[] UiCreditsGain(Random rng)
        {
            var a = Bell(0.14, 1568.0, 0.035, 0.002, new double[] { 1.0, 0.4, 0.2 });
            var b = Shift(Bell(0.14, 2093.0, 0.045, 0.002, new double[] { 1.0, 0.35, 0.15 }), 0.045);
            return Finish(Mix(0.14, Gain(a, 0.7), Gain(b, 0.8)), 0.78);
        }

        public static double[] UiCreditsSpend(Random rng)
        {
            var a = ToneSweep(0.14, 330, 210, 0.6, 0.002, 0.035, 0, 2);
            var t = Gain(NoiseBurst(0.03, 0.006, 0.001, false, rng), 0.35);
            Dsp.Filter(t, Dsp.BandPass(2000, 1.0));
            return Finish(Mix(0.14, a, t), 0.78);
        }

        // =================================================================== EREIGNISSE

        /// <summary>Dunkles Horn/Schwellklang für Wellenstarts, Boss usw.</summary>
        static double[] BrassNote(double dur, double freq, double attack, double release, double gain, Random rng)
        {
            int n = (int)(dur * SR);
            var d = new double[n];
            double p1 = rng.NextDouble(), p2 = rng.NextDouble(), p3 = rng.NextDouble();
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double env = Dsp.Adsr(t, attack, 0.5, 0.82, release, Math.Max(0.01, dur - release));
                double vib = 1.0 + 0.004 * Math.Sin(Dsp.TWO_PI * 4.6 * t + p1 * 6.0);
                double v = Dsp.BandSaw(freq * vib * t + p1, freq, 16) + 0.4 * Dsp.BandSaw(freq * 1.006 * vib * t + p2, freq, 12);
                d[i] = v * env * gain;
            }
            return d;
        }

        public static double[] EventWaveStart(Random rng)
        {
            double dur = 1.9;
            var horn = Dsp.Buf(dur);
            Dsp.Add(horn, BrassNote(1.25, Dsp.Midi(38), 0.16, 0.4, 0.55, rng), 1.0, 0.0);
            Dsp.Add(horn, BrassNote(1.25, Dsp.Midi(45), 0.18, 0.4, 0.45, rng), 1.0, 0.02);
            Dsp.Add(horn, BrassNote(1.4, Dsp.Midi(50), 0.26, 0.5, 0.4, rng), 1.0, 0.32);
            Dsp.Add(horn, BrassNote(1.2, Dsp.Midi(57), 0.3, 0.45, 0.3, rng), 1.0, 0.42);
            Dsp.Filter(horn, Dsp.LowPass(1500, 0.8));
            var sub = ToneSweep(1.3, 75, 38, 0.4, 0.02, 0.5, 0, 0);
            var swell = NoiseBurst(1.6, 0.6, 0.9, true, rng);
            Dsp.SweepBandPass(swell, 300, 2400, 1.2, 1.2);
            var cym = Gain(NoiseBurst(1.2, 0.45, 0.5, false, rng), 0.35);
            Dsp.Filter(cym, Dsp.HighPass(3800, 0.8));
            var mix = Mix(dur, Gain(horn, 0.8), Gain(sub, 0.8), Gain(swell, 0.35), Gain(cym, 0.35));
            return Finish(Dsp.ReverbMono(mix, 0.55, 0.3, 0.3, 0.86), 0.9);
        }

        public static double[] EventWaveClear(Random rng)
        {
            double dur = 1.7;
            var buf = Dsp.Buf(dur);
            double[] arp = { 58, 62, 65, 69, 74, 77 };
            for (int i = 0; i < arp.Length; i++)
            {
                double f = Dsp.Midi(arp[i]);
                var n = Bell(0.95, f, 0.22, 0.005, new double[] { 1.0, 0.4, 0.22, 0.1, 0.05 });
                Dsp.Add(buf, n, 0.5, 0.075 * i);
                var s = BrassNote(0.6, f * 0.5, 0.05, 0.3, 0.22, rng);
                Dsp.Add(buf, s, 1.0, 0.075 * i);
            }
            var pad = Dsp.Buf(dur);
            foreach (double note in new double[] { 62, 69, 74 })
                Dsp.Add(pad, SustainPad(dur, Dsp.Midi(note), 0.25, 0.5, 0.4, rng), 1.0, 0);
            Dsp.Filter(pad, Dsp.LowPass(1800, 0.7));
            var mix = Mix(dur, buf, Gain(pad, 0.35));
            return Finish(Dsp.ReverbMono(mix, 0.55, 0.35, 0.28, 0.86), 0.86);
        }

        static double[] SustainPad(double dur, double freq, double attack, double release, double gain, Random rng)
        {
            int n = (int)(dur * SR);
            var d = new double[n];
            double p1 = rng.NextDouble(), p2 = rng.NextDouble();
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double env = Dsp.Adsr(t, attack, 0.9, 0.85, release, Math.Max(0.01, dur - release));
                double vib = 1.0 + 0.0025 * Math.Sin(Dsp.TWO_PI * 4.2 * t + p1 * 6.0);
                double v = Dsp.BandSaw(freq * vib * t + p1, freq, 10) * 0.6 + Dsp.BandSaw(freq * 1.004 * t + p2, freq, 8) * 0.45;
                d[i] = v * env * gain;
            }
            return d;
        }

        public static double[] EventAutostart(Random rng)
        {
            var a = Bell(0.16, 987.8, 0.04, 0.002, new double[] { 1.0, 0.3, 0.15 });
            var b = Shift(Bell(0.16, 1318.5, 0.05, 0.002, new double[] { 1.0, 0.28 }), 0.09);
            var t = Gain(NoiseBurst(0.03, 0.005, 0.001, false, rng), 0.3);
            Dsp.Filter(t, Dsp.HighPass(2400, 0.8));
            return Finish(Mix(0.3, a, b, t), 0.82);
        }

        public static double[] EventBossAppear(Random rng)
        {
            double dur = 2.6;
            var buf = Dsp.Buf(dur);
            // Tiefe Blechbläser-Akkorde (D-moll-Cluster) + aufsteigende Sirene
            double[] low = { 26, 38, 41, 45 };
            for (int i = 0; i < low.Length; i++)
            {
                var b = BrassNote(1.9, Dsp.Midi(low[i]), 0.12 + 0.03 * i, 0.6, 0.5, rng);
                Dsp.Add(buf, b, 1.0, 0.05 * i);
            }
            var horn = Dsp.Buf(dur);
            for (int i = 0; i < horn.Length; i++)
            {
                double t = (double)i / SR;
                double k = Dsp.Clamp(t / 2.0, 0, 1);
                double f = 110.0 * Math.Pow(2.0, k * 0.84) * (1.0 + 0.012 * Math.Sin(Dsp.TWO_PI * 5.5 * t));
                double env = Math.Min(1.0, t / 0.35) * (t < 1.85 ? 1.0 : Math.Exp(-(t - 1.85) / 0.28));
                horn[i] = (Dsp.BandSaw(f * t, f, 14) + 0.5 * Dsp.BandSaw(f * 1.5 * t, f * 1.5, 10)) * env;
            }
            Dsp.Filter(horn, Dsp.LowPass(2400, 0.9));
            var sub = ToneSweep(1.4, 70, 30, 0.4, 0.004, 0.42, 0, 0);
            var riser = NoiseBurst(2.1, 0.9, 1.3, true, rng);
            Dsp.SweepBandPass(riser, 250, 3200, 1.3, 1.6);
            var hit = MetalClang(1.6, 82.0, 0.5, 0.5, rng);
            Dsp.Filter(hit, Dsp.LowPass(1600, 0.8));
            var mix = Mix(dur, buf, Gain(horn, 0.5), Gain(sub, 0.85), Gain(riser, 0.35), Gain(hit, 0.35));
            return Finish(Dsp.ReverbMono(mix, 0.6, 0.3, 0.32, 0.85), 0.92);
        }

        public static double[] EventBossDamage(Random rng)
        {
            double dur = 1.1;
            var groan = MetalClang(1.0, 64.0, 0.38, 0.45, rng);
            Dsp.Filter(groan, Dsp.LowPass(1300, 0.9));
            int n = groan.Length;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double wob = 1.0 + 0.35 * Math.Sin(Dsp.TWO_PI * 11.0 * t - 0.55 * t * t * 2.0) * Math.Exp(-t / 0.5);
                groan[i] *= wob * Math.Exp(-t / 0.45);
            }
            var sub = ToneSweep(0.8, 95, 36, 0.5, 0.003, 0.22, 0, 0);
            var noise = NoiseBurst(0.7, 0.2, 0.004, true, rng);
            Dsp.Filter(noise, Dsp.LowPass(1800, 0.8));
            var mix = Mix(dur, Gain(groan, 0.8), Gain(sub, 0.8), Gain(noise, 0.4));
            return Finish(Dsp.ReverbMono(mix, 0.5, 0.35, 0.22, 0.9), 0.9);
        }

        public static double[] EventBaseBreach(Random rng)
        {
            double dur = 1.2;
            var buf = Dsp.Buf(dur);
            // Zweiton-Alarm (Klaxon) + Einschlag
            for (int k = 0; k < 3; k++)
            {
                double f = (k % 2 == 0) ? 587.0 : 440.0;
                int len = (int)(0.2 * SR);
                var seg = new double[len];
                for (int i = 0; i < len; i++)
                {
                    double t = (double)i / SR;
                    double env = Math.Min(1.0, t / 0.012) * Math.Min(1.0, (0.2 - t) / 0.03);
                    double ph = f * t;
                    seg[i] = (Dsp.Tri(ph) * 0.7 + Dsp.Square(ph * 0.5) * 0.18) * env;
                }
                Dsp.Filter(seg, Dsp.BandPass(f * 1.2, 1.4));
                Dsp.Add(buf, seg, 0.5, 0.19 * k);
            }
            var sub = ToneSweep(0.9, 105, 34, 0.45, 0.003, 0.26, 0, 0);
            var crunch = NoiseBurst(0.8, 0.22, 0.003, false, rng);
            Dsp.SweepLowPass(crunch, 3200, 250, 0.8, 0.5);
            var mix = Mix(dur, buf, Gain(sub, 0.85), Gain(crunch, 0.5));
            return Finish(Dsp.ReverbMono(mix, 0.5, 0.35, 0.2, 0.9), 0.9);
        }

        public static double[] EventVictorySting(Random rng)
        {
            double dur = 3.0;
            var buf = Dsp.Buf(dur);
            // Aufsteigende Fanfare in D-Dur
            double[][] fan = new double[][] {
                new double[] { 0.00, 50, 0.16 }, new double[] { 0.16, 57, 0.16 }, new double[] { 0.32, 62, 0.16 },
                new double[] { 0.48, 66, 0.22 }, new double[] { 0.72, 69, 0.30 }, new double[] { 1.00, 74, 1.5 }
            };
            for (int i = 0; i < fan.Length; i++)
            {
                double f = Dsp.Midi(fan[i][1]);
                var n = BrassNote(fan[i][2] + 0.35, f, 0.025, 0.25, 0.5, rng);
                Dsp.Add(buf, n, 1.0, fan[i][0]);
                var n2 = BrassNote(fan[i][2] + 0.35, f * 0.5, 0.03, 0.25, 0.35, rng);
                Dsp.Add(buf, n2, 1.0, fan[i][0]);
            }
            foreach (double note in new double[] { 50, 57, 62, 66, 69, 74 })
                Dsp.Add(buf, SustainPad(2.0, Dsp.Midi(note), 0.25, 0.9, 0.25, rng), 1.0, 1.0);
            var timp = ToneSweep(0.9, 95, 48, 0.4, 0.004, 0.3, 0, 0);
            Dsp.Add(buf, timp, 0.7, 0.0);
            Dsp.Add(buf, Gain(timp, 0.8), 1.0, 0.48);
            var cym = NoiseBurst(1.8, 0.7, 0.4, false, rng);
            Dsp.Filter(cym, Dsp.HighPass(4200, 0.8));
            Dsp.Add(buf, cym, 0.3, 1.0);
            Dsp.Filter(buf, Dsp.LowPass(5200, 0.7));
            return Finish(Dsp.ReverbMono(buf, 0.6, 0.3, 0.3, 0.85), 0.92);
        }

        public static double[] EventDefeatSting(Random rng)
        {
            double dur = 2.8;
            var buf = Dsp.Buf(dur);
            double[] low = { 50, 45, 41, 38 };
            for (int i = 0; i < low.Length; i++)
                Dsp.Add(buf, BrassNote(2.4, Dsp.Midi(low[i]), 0.12, 1.2, 0.5, rng), 1.0, 0.10 * i);
            var sub = ToneSweep(1.8, 70, 29, 0.5, 0.01, 0.6, 0, 0);
            var hit = NoiseBurst(1.2, 0.3, 0.004, true, rng);
            Dsp.SweepLowPass(hit, 2400, 180, 0.8, 0.5);
            Dsp.Filter(buf, Dsp.LowPass(1400, 0.7));
            var mix = Mix(dur, buf, Gain(sub, 0.8), Gain(hit, 0.45));
            return Finish(Dsp.ReverbMono(mix, 0.6, 0.4, 0.34, 0.84), 0.9);
        }

        public static double[] EventBuildTower(Random rng)
        {
            double dur = 0.62;
            int n = (int)(dur * SR);
            var servo = new double[n];
            double ph = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double f;
                if (t < 0.18) f = Dsp.Lerp(280, 520, t / 0.18);
                else if (t < 0.36) f = Dsp.Lerp(520, 380, (t - 0.18) / 0.18);
                else f = Dsp.Lerp(380, 240, (t - 0.36) / 0.26);
                ph += f / SR;
                double env = Math.Min(1.0, t / 0.01) * (t < 0.44 ? 1.0 : Math.Exp(-(t - 0.44) / 0.05));
                servo[i] = (Dsp.Saw(ph) * 0.45 + Dsp.Tri(ph * 2.0) * 0.25) * env;
            }
            Dsp.Filter(servo, Dsp.BandPass(700, 0.9));
            var clank = Shift(MetalClang(0.32, 190.0, 0.09, 0.55, rng), 0.30);
            var crunch = Shift(Gain(NoiseBurst(0.2, 0.05, 0.006, true, rng), 0.5), 0.29);
            Dsp.Filter(crunch, Dsp.BandPass(1800, 0.8));
            var thump = Shift(ToneSweep(0.3, 130, 55, 0.5, 0.002, 0.07, 0, 0), 0.31);
            var mix = Mix(dur, Gain(servo, 0.55), Gain(clank, 0.7), crunch, Gain(thump, 0.7));
            return Finish(Dsp.ReverbMono(mix, 0.35, 0.35, 0.14, 0.92), 0.86);
        }

        public static double[] EventTowerUpgrade(Random rng)
        {
            double dur = 0.95;
            var buf = Dsp.Buf(dur);
            int n = (int)(0.6 * SR);
            var rise = new double[n];
            double ph = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double k = t / 0.6;
                double f = 240.0 * Math.Pow(5.2, k);
                ph += f / SR;
                double env = Math.Pow(k, 1.3) * Math.Min(1.0, (0.6 - t) / 0.03);
                rise[i] = (Dsp.BandSaw(ph, f, 8) * 0.6 + Math.Sin(Dsp.TWO_PI * ph * 2.0) * 0.25) * env;
            }
            Dsp.Add(buf, rise, 0.55, 0.0);
            var chime = Bell(0.7, 1174.7, 0.22, 0.004, new double[] { 1.0, 0.4, 0.22, 0.1 });
            Dsp.Add(buf, chime, 0.6, 0.48);
            Dsp.Add(buf, Shift(Bell(0.6, 1760.0, 0.18, 0.004, new double[] { 1.0, 0.35, 0.15 }), 0.54), 0.45, 0.0);
            Dsp.Add(buf, Shift(MetalClang(0.3, 240.0, 0.08, 0.6, rng), 0.44), 0.45, 0.0);
            Dsp.Add(buf, Shift(ToneSweep(0.35, 140, 55, 0.5, 0.002, 0.09, 0, 0), 0.46), 0.6, 0.0);
            return Finish(Dsp.ReverbMono(buf, 0.45, 0.3, 0.22, 0.9), 0.88);
        }

        public static double[] EventTowerSell(Random rng)
        {
            double dur = 0.46;
            var down = ToneSweep(0.4, 520, 110, 0.7, 0.004, 0.16, 0, 2);
            var w = NoiseBurst(0.35, 0.12, 0.02, true, rng);
            Dsp.SweepBandPass(w, 1800, 350, 1.0, 0.6);
            var coin = Shift(Gain(UiCreditsGain(rng), 0.5), 0.2);
            var mix = Mix(dur, Gain(down, 0.6), Gain(w, 0.45), coin);
            return Finish(Dsp.ReverbMono(mix, 0.3, 0.4, 0.12, 0.92), 0.82);
        }

        // =================================================================== WAFFEN

        public static double[] BlasterShot(Random rng, int variant)
        {
            double[] bases = { 1680, 1900, 1520 };
            double[] ends = { 190, 230, 170 };
            double dur = 0.30;
            double f0 = bases[variant % 3], f1 = ends[variant % 3];
            // Hauptschuss: schneller fallender Ton mit kräftiger zweiter Harmonischer
            int n = (int)(dur * SR);
            var core = new double[n];
            double ph = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double k = Math.Pow(Dsp.Clamp(t / 0.16, 0, 1), 0.55);
                double f = f0 * Math.Pow(f1 / f0, k);
                ph += f / SR;
                double env = Math.Min(1.0, t / 0.0015) * Math.Exp(-t / (0.038 + 0.008 * variant));
                double s = Math.Sin(Dsp.TWO_PI * ph) * 0.72 + Math.Sin(Dsp.TWO_PI * ph * 2.02) * 0.34 + Dsp.Saw(ph * 0.5) * 0.16;
                core[i] = s * env;
            }
            var crack = NoiseBurst(0.12, 0.012, 0.0008, false, rng);
            Dsp.Filter(crack, Dsp.HighPass(1400, 0.8));
            Dsp.Filter(crack, Dsp.LowPass(7500, 0.7));
            var punch = ToneSweep(0.2, 210, 62, 0.5, 0.0015, 0.05, 0, 0);
            var mech = Gain(NoiseBurst(0.03, 0.006, 0.0008, false, rng), 0.35);
            Dsp.Filter(mech, Dsp.BandPass(3200, 1.4));
            var mix = Mix(dur, Gain(core, 0.85), Gain(crack, 0.6), Gain(punch, 0.55), mech);
            return Finish(Dsp.ReverbMono(mix, 0.28, 0.45, 0.10, 0.94), 0.92);
        }

        public static double[] BlasterHeavyShot(Random rng, int variant)
        {
            double[] bases = { 980, 1120, 880 };
            double dur = 0.46;
            double f0 = bases[variant % 3];
            // Kurze Aufladung (35 ms aufsteigender Brumm) + schwerer Schuss
            int n = (int)(dur * SR);
            var core = new double[n];
            double ph = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double env, f;
                if (t < 0.04)
                {
                    double k = t / 0.04;
                    f = Dsp.Lerp(110, 330, k);
                    env = k * 0.55;
                }
                else
                {
                    double tt = t - 0.04;
                    double k = Math.Pow(Dsp.Clamp(tt / 0.24, 0, 1), 0.5);
                    f = f0 * Math.Pow(0.105, k);
                    env = Math.Min(1.0, tt / 0.002) * Math.Exp(-tt / 0.065);
                }
                ph += f / SR;
                core[i] = (Dsp.Saw(ph) * 0.55 + Math.Sin(Dsp.TWO_PI * ph) * 0.5 + Math.Sin(Dsp.TWO_PI * ph * 0.5) * 0.3) * env;
            }
            Dsp.Filter(core, Dsp.LowPass(3800, 0.8));
            var crack = Shift(NoiseBurst(0.22, 0.028, 0.001, false, rng), 0.04);
            Dsp.Filter(crack, Dsp.LowPass(5200, 0.7));
            Dsp.Filter(crack, Dsp.HighPass(600, 0.7));
            var sub = Shift(ToneSweep(0.34, 140, 42, 0.5, 0.002, 0.1, 0, 0), 0.04);
            var clunk = Shift(Gain(MetalClang(0.16, 420.0, 0.03, 0.5, rng), 0.4), 0.0);
            var mix = Mix(dur, Gain(core, 0.9), Gain(crack, 0.55), Gain(sub, 0.85), clunk);
            return Finish(Dsp.ReverbMono(mix, 0.32, 0.4, 0.14, 0.92), 0.94);
        }

        public static double[] IonShot(Random rng, int variant)
        {
            double dur = 0.58;
            double baseF = 1.0 + 0.08 * variant;
            int n = (int)(dur * SR);
            var buf = new double[n];
            // Aufladen: aufsteigender FM-Chirp + Knistern
            double ph = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                if (t < 0.14)
                {
                    double k = t / 0.14;
                    double f = (260.0 + 1250.0 * k * k) * baseF;
                    ph += f / SR;
                    double mod = Math.Sin(Dsp.TWO_PI * ph * 0.5) * 2.4 * k;
                    double env = k * k * 0.8;
                    buf[i] += Math.Sin(Dsp.TWO_PI * ph + mod) * env;
                }
            }
            var crackle = NoiseBurst(0.5, 0.16, 0.02, false, rng);
            for (int i = 0; i < crackle.Length; i++)
            {
                double t = (double)i / SR;
                double am = 0.25 + 0.75 * Math.Pow(Math.Abs(Math.Sin(Dsp.TWO_PI * (52.0 + 9.0 * variant) * t + 0.3 * Math.Sin(Dsp.TWO_PI * 13.0 * t))), 3.0);
                crackle[i] *= am;
            }
            Dsp.SweepBandPass(crackle, 3400, 700, 1.6, 0.8);
            Dsp.Add(buf, Gain(crackle, 0.55), 1.0, 0.12);
            // Entladung: fallender Zap mit Flattermodulation
            int n2 = (int)(0.4 * SR);
            var zap = new double[n2];
            double p2 = 0;
            for (int i = 0; i < n2; i++)
            {
                double t = (double)i / SR;
                double k = Math.Pow(Dsp.Clamp(t / 0.3, 0, 1), 0.45);
                double f = 2650.0 * baseF * Math.Pow(0.10, k);
                p2 += f / SR;
                double flut = 0.55 + 0.45 * Math.Sin(Dsp.TWO_PI * (95.0 - 40.0 * t) * t);
                double env = Math.Min(1.0, t / 0.002) * Math.Exp(-t / 0.11);
                zap[i] = (Math.Sin(Dsp.TWO_PI * p2 + 1.3 * Math.Sin(Dsp.TWO_PI * p2 * 2.0)) * 0.7 + Dsp.Tri(p2 * 0.5) * 0.3) * env * flut;
            }
            Dsp.Add(buf, Gain(zap, 0.8), 1.0, 0.13);
            var sub = Shift(ToneSweep(0.3, 150, 60, 0.5, 0.002, 0.09, 0, 0), 0.13);
            Dsp.Add(buf, Gain(sub, 0.45), 1.0, 0.0);
            return Finish(Dsp.ReverbMono(buf, 0.35, 0.35, 0.14, 0.92), 0.9);
        }

        /// <summary>Lichtschwert-Wisch: Bandrauschen-Schwung + brummender Kern mit Pitch-Bogen.</summary>
        public static double[] SabreSwing(Random rng, bool ahsoka, int variant)
        {
            double dur = 0.40;
            double humF = ahsoka ? 155.0 : 105.0;
            double sweepLo = 420, sweepHi = ahsoka ? 3400 : 2500;
            double[] bend = ahsoka ? new double[] { 1.0, 1.22, 0.94 } : new double[] { 1.0, 1.16, 0.92 };
            if (variant == 1) { bend = ahsoka ? new double[] { 1.28, 1.0, 0.9 } : new double[] { 1.2, 1.0, 0.9 }; }
            if (variant == 2) { bend = ahsoka ? new double[] { 0.92, 1.1, 1.26, 0.92 } : new double[] { 0.9, 1.08, 1.2, 0.9 }; }
            int n = (int)(dur * SR);
            var buf = new double[n];
            _sweepCenters = new double[n];
            _sweepGains = new double[n];
            // Wisch: Bandrauschen mit glockenförmiger Hüllkurve, Mittenfrequenz folgt dem Bogen
            double peakPos = variant == 1 ? 0.32 : 0.45;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double k = t / dur;
                double bell = Math.Pow(Math.Sin(Math.PI * Math.Pow(k, peakPos < 0.4 ? 1.25 : 0.9)), 1.6);
                double center = sweepLo * Math.Pow(sweepHi / sweepLo, bell);
                // Kaskade aus zwei Bandpässen für schmalen, luftigen Wisch
                double w = rng.NextDouble() * 2.0 - 1.0;
                buf[i] = w * bell;
                // Mittenfrequenz merken (separater Durchlauf unten)
                _sweepCenters[i] = center;
                _sweepGains[i] = bell;
            }
            var wisch = new double[n];
            var bp1 = Dsp.BandPass(900, 2.2); var bp2 = Dsp.BandPass(900, 2.2);
            int block = 32;
            for (int s = 0; s < n; s += block)
            {
                double c = _sweepCenters[Math.Min(n - 1, s + block / 2)];
                bp1 = Dsp.BandPass(c, 2.4); bp2 = Dsp.BandPass(c * 1.5, 2.8);
                int e = Math.Min(n, s + block);
                for (int i = s; i < e; i++)
                {
                    double w = (rng.NextDouble() * 2.0 - 1.0);
                    wisch[i] = (bp1.Tick(w) + 0.5 * bp2.Tick(w)) * _sweepGains[i];
                }
            }
            Dsp.Add(buf, Gain(wisch, 1.0), 0.9, 0.0);
            // Brummkern mit Pitch-Bogen (Klingen-Doppler)
            double ph = 0, ph2 = 0, ph3 = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double k = t / dur;
                // Bogen: von 1.0 auf Bend-Spitze und zurück
                double b = bend[0] + (bend[1] - bend[0]) * Dsp.Smooth(k / 0.45);
                if (bend.Length >= 4)
                {
                    b = bend[0] + (bend[1] - bend[0]) * Dsp.Smooth(k / 0.3) + (bend[2] - bend[1]) * Dsp.Smooth((k - 0.3) / 0.35);
                    b += (1.0 - bend[2]) * Dsp.Smooth((k - 0.65) / 0.35) * 0.0;
                    double b4 = bend[3] * Dsp.Smooth((k - 0.65) / 0.35);
                    b = Dsp.Lerp(b, b4, Dsp.Smooth((k - 0.65) / 0.35));
                }
                else
                {
                    b = bend[0] + (bend[1] - bend[0]) * Dsp.Smooth(k / 0.45) + (bend[2] - bend[1]) * Dsp.Smooth((k - 0.45) / 0.55);
                }
                double f = humF * b;
                ph += f / SR; ph2 += f * 1.5 / SR; ph3 += f * 0.5 / SR;
                double env = Math.Pow(Math.Sin(Math.PI * Dsp.Clamp(k, 0, 1)), 0.7);
                double hum = (Dsp.Saw(ph) * 0.5 + Dsp.Saw(ph2) * 0.35 + Dsp.Tri(ph3) * 0.4 + Math.Sin(Dsp.TWO_PI * ph2 * 2.0) * 0.12) * env;
                buf[i] += hum * 0.75;
            }
            Dsp.Filter(buf, Dsp.HighPass(70, 0.7));
            Dsp.Filter(buf, Dsp.LowPass(ahsoka ? 6500 : 4800, 0.7));
            return Finish(Dsp.ReverbMono(buf, 0.35, 0.35, 0.12, 0.93), 0.88);
        }
        [ThreadStatic] static double[] _sweepCenters;
        [ThreadStatic] static double[] _sweepGains;

        public static double[] SabreThrow(Random rng, bool ahsoka)
        {
            double dur = 0.62;
            double humF = ahsoka ? 150.0 : 104.0;
            int n = (int)(dur * SR);
            var buf = new double[n];
            double ph = 0, ph2 = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double k = t / dur;
                double env = Math.Pow(Math.Sin(Math.PI * Math.Pow(k, 0.8)), 0.8);
                double f = humF * (1.0 + 0.35 * Math.Sin(Math.PI * k));
                ph += f / SR; ph2 += f * 1.5 / SR;
                // Rotations-Flattern (Klingenwirbel)
                double spin = 0.72 + 0.28 * Math.Sin(Dsp.TWO_PI * (16.0 + 4.0 * k) * t);
                double hum = (Dsp.Saw(ph) * 0.5 + Dsp.Saw(ph2) * 0.35 + Math.Sin(Dsp.TWO_PI * ph2 * 2.0) * 0.12) * env * spin;
                buf[i] += hum * 0.7;
            }
            var w = NoiseBurst(dur, 0.2, 0.1, false, rng);
            Dsp.SweepBandPass(w, 500, 3200, 1.6, 1.0);
            for (int i = 0; i < w.Length; i++)
            {
                double t = (double)i / SR;
                w[i] *= 0.65 + 0.35 * Math.Sin(Dsp.TWO_PI * 18.0 * t);
            }
            Dsp.Add(buf, Gain(w, 0.55), 1.0, 0.0);
            Dsp.Filter(buf, Dsp.LowPass(ahsoka ? 6200 : 4600, 0.7));
            return Finish(Dsp.ReverbMono(buf, 0.4, 0.35, 0.15, 0.92), 0.88);
        }

        public static double[] SabreIgnite(Random rng, bool ahsoka)
        {
            double dur = 0.85;
            double humF = ahsoka ? 150.0 : 104.0;
            int n = (int)(dur * SR);
            var buf = new double[n];
            double ph = 0, ph2 = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double k = Dsp.Clamp(t / 0.34, 0, 1);
                double pitch = Dsp.Lerp(0.42, 1.0, 1.0 - Math.Pow(1.0 - k, 2.2));
                double f = humF * pitch;
                ph += f / SR; ph2 += f * 1.5 / SR;
                double env = Math.Min(1.0, t / 0.18) * (t < 0.5 ? 1.0 : Math.Exp(-(t - 0.5) / 0.16));
                double hiss = Math.Sin(Dsp.TWO_PI * ph2 * 3.0) * 0.10 * Math.Exp(-t / 0.25);
                buf[i] += (Dsp.Saw(ph) * 0.45 + Dsp.Saw(ph2) * 0.3 + Math.Sin(Dsp.TWO_PI * ph2 * 2.0) * 0.12 + hiss) * env;
            }
            var bloom = NoiseBurst(0.5, 0.12, 0.05, false, rng);
            Dsp.SweepBandPass(bloom, 700, 4200, 1.8, 0.6);
            Dsp.Add(buf, Gain(bloom, 0.5), 1.0, 0.02);
            var shimmer = Bell(0.6, ahsoka ? 1244.5 : 830.6, 0.18, 0.02, new double[] { 1.0, 0.4, 0.2 });
            Dsp.Add(buf, Gain(shimmer, 0.25), 1.0, 0.1);
            Dsp.Filter(buf, Dsp.LowPass(ahsoka ? 6000 : 4600, 0.7));
            return Finish(Dsp.ReverbMono(buf, 0.4, 0.35, 0.16, 0.92), 0.88);
        }

        public static double[] SabreRetract(Random rng, bool ahsoka)
        {
            double dur = 0.68;
            double humF = ahsoka ? 150.0 : 104.0;
            int n = (int)(dur * SR);
            var buf = new double[n];
            double ph = 0, ph2 = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double k = Dsp.Clamp(t / 0.42, 0, 1);
                double pitch = Dsp.Lerp(1.0, 0.38, k * k);
                double f = humF * pitch;
                ph += f / SR; ph2 += f * 1.5 / SR;
                double env = Math.Min(1.0, t / 0.01) * Math.Exp(-Math.Max(0, t - 0.08) / 0.17);
                buf[i] += (Dsp.Saw(ph) * 0.45 + Dsp.Saw(ph2) * 0.3 + Math.Sin(Dsp.TWO_PI * ph2 * 2.0) * 0.12) * env;
            }
            var hiss = NoiseBurst(0.4, 0.1, 0.006, false, rng);
            Dsp.SweepBandPass(hiss, 3600, 500, 1.8, 0.7);
            Dsp.Add(buf, Gain(hiss, 0.45), 1.0, 0.0);
            Dsp.Filter(buf, Dsp.LowPass(5000, 0.7));
            return Finish(Dsp.ReverbMono(buf, 0.35, 0.4, 0.13, 0.92), 0.85);
        }

        public static double[] HitSabre(Random rng, int variant)
        {
            double dur = 0.38;
            double baseF = variant == 0 ? 860.0 : 1040.0;
            var clash = MetalClang(0.34, baseF, 0.055, 0.9, rng);
            Dsp.Filter(clash, Dsp.HighPass(500, 0.7));
            var sizzle = NoiseBurst(0.36, 0.075, 0.002, false, rng);
            for (int i = 0; i < sizzle.Length; i++)
            {
                double t = (double)i / SR;
                sizzle[i] *= 0.35 + 0.65 * Math.Pow(Math.Abs(Math.Sin(Dsp.TWO_PI * 118.0 * t + 0.6 * Math.Sin(Dsp.TWO_PI * 31.0 * t))), 2.0);
            }
            Dsp.Filter(sizzle, Dsp.HighPass(2400, 0.8));
            var thump = ToneSweep(0.2, 150, 62, 0.5, 0.002, 0.05, 0, 0);
            var mix = Mix(dur, Gain(clash, 0.75), Gain(sizzle, 0.5), Gain(thump, 0.55));
            return Finish(Dsp.ReverbMono(mix, 0.3, 0.35, 0.12, 0.93), 0.9);
        }

        public static double[] HitBlaster(Random rng, int targetClass, int variant)
        {
            // targetClass: 0 Trooper (hell, klein), 1 AT-ST (metallisch), 2 AT-AT (massiv, tiefer)
            double dur = targetClass == 0 ? 0.28 : (targetClass == 1 ? 0.34 : 0.4);
            double baseF = targetClass == 0 ? 760.0 : (targetClass == 1 ? 310.0 : 165.0);
            double fizzA = (targetClass == 0 ? 2400.0 : 1700.0) * (variant == 0 ? 1.0 : 1.12);
            var fizz = NoiseBurst(dur, targetClass == 0 ? 0.030 : 0.05, 0.001, false, rng);
            Dsp.SweepBandPass(fizz, fizzA, fizzA * 0.25, 1.2, 0.6);
            var clank = MetalClang(dur, baseF, targetClass == 2 ? 0.12 : 0.055, targetClass == 0 ? 0.5 : 0.65, rng);
            Dsp.Filter(clank, Dsp.LowPass(targetClass == 2 ? 1800 : 3600, 0.8));
            var thump = ToneSweep(0.22, targetClass == 2 ? 95 : 170, targetClass == 2 ? 34 : 70, 0.5, 0.0015, 0.05, 0, 0);
            double lowGain = targetClass == 2 ? 0.8 : 0.45;
            var mix = Mix(dur, Gain(fizz, 0.6), Gain(clank, 0.55), Gain(thump, lowGain));
            return Finish(Dsp.ReverbMono(mix, targetClass == 0 ? 0.25 : 0.4, 0.4, targetClass == 0 ? 0.08 : 0.16, 0.93), 0.88);
        }

        public static double[] HitIon(Random rng, int variant)
        {
            double dur = 0.46;
            double baseF = variant == 0 ? 1.0 : 1.14;
            int n = (int)(dur * SR);
            var buf = new double[n];
            double ph = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double k = Math.Pow(Dsp.Clamp(t / 0.3, 0, 1), 0.5);
                double f = 2200.0 * baseF * Math.Pow(0.09, k);
                ph += f / SR;
                double env = Math.Min(1.0, t / 0.002) * Math.Exp(-t / 0.10);
                double flut = 0.55 + 0.45 * Math.Sin(Dsp.TWO_PI * (110.0 - 50.0 * t) * t);
                buf[i] += (Math.Sin(Dsp.TWO_PI * ph + 1.4 * Math.Sin(Dsp.TWO_PI * ph * 1.5)) * 0.6 + Dsp.Tri(ph * 0.5) * 0.3) * env * flut;
            }
            var crackle = NoiseBurst(0.42, 0.10, 0.002, false, rng);
            for (int i = 0; i < crackle.Length; i++)
            {
                double t = (double)i / SR;
                crackle[i] *= 0.25 + 0.75 * Math.Pow(Math.Abs(Math.Sin(Dsp.TWO_PI * 74.0 * t + 0.5 * Math.Sin(Dsp.TWO_PI * 17.0 * t))), 3.0);
            }
            Dsp.Filter(crackle, Dsp.BandPass(2600, 1.2));
            Dsp.Add(buf, Gain(crackle, 0.6), 1.0, 0.0);
            Dsp.Add(buf, Gain(ToneSweep(0.24, 120, 48, 0.5, 0.002, 0.06, 0, 0), 0.5), 1.0, 0.0);
            return Finish(Dsp.ReverbMono(buf, 0.32, 0.35, 0.12, 0.93), 0.88);
        }

        public static double[] ExplosionSabre(Random rng, int variant)
        {
            double dur = 0.75;
            double baseF = variant == 0 ? 220.0 : 262.0;
            int n = (int)(dur * SR);
            var buf = new double[n];
            // Energetischer Blitz: fallendes breites Rauschband + Saber-Kern + Sizzle
            var shimmer = NoiseBurst(dur, 0.16, 0.002, false, rng);
            Dsp.SweepBandPass(shimmer, 3600, 420, 1.1, 0.55);
            Dsp.Add(buf, Gain(shimmer, 0.7), 1.0, 0.0);
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double env = Math.Min(1.0, t / 0.004) * Math.Exp(-t / 0.16);
                double f = baseF * (1.0 + 0.45 * Math.Exp(-t / 0.05));
                double s = (Dsp.Saw(f * t) * 0.4 + Math.Sin(Dsp.TWO_PI * f * 2.0 * t) * 0.3 + Math.Sin(Dsp.TWO_PI * f * 0.5 * t) * 0.5);
                buf[i] += s * env * 0.55;
            }
            var thump = ToneSweep(0.4, 110, 40, 0.5, 0.002, 0.11, 0, 0);
            Dsp.Add(buf, Gain(thump, 0.7), 1.0, 0.0);
            var sizzle = NoiseBurst(0.6, 0.2, 0.02, false, rng);
            for (int i = 0; i < sizzle.Length; i++)
            {
                double t = (double)i / SR;
                sizzle[i] *= 0.3 + 0.7 * Math.Pow(Math.Abs(Math.Sin(Dsp.TWO_PI * 62.0 * t + 0.4 * Math.Sin(Dsp.TWO_PI * 19.0 * t))), 2.0);
            }
            Dsp.Filter(sizzle, Dsp.HighPass(1900, 0.8));
            Dsp.Add(buf, Gain(sizzle, 0.32), 1.0, 0.05);
            Dsp.Filter(buf, Dsp.LowPass(7000, 0.7));
            return Finish(Dsp.ReverbMono(buf, 0.45, 0.3, 0.18, 0.9), 0.9);
        }

        /// <summary>Mehrschichtige schwere Explosion (Sub, Körper, Krack, Rumpeln, Trümmer).</summary>
        public static double[] ExplosionHeavy(Random rng, double dur, double power, int variant)
        {
            int n = (int)(dur * SR);
            var buf = new double[n];
            double p = power; // 1.0 = Artillerie/AT-ST, 1.6 = AT-AT
            // Initialer Krack
            var crack = NoiseBurst(0.14, 0.018, 0.0008, false, rng);
            Dsp.Filter(crack, Dsp.HighPass(1300, 0.8));
            Dsp.Filter(crack, Dsp.LowPass(8000, 0.7));
            Dsp.Add(buf, Gain(crack, 0.75), 1.0, 0.0);
            // Sub-Bass-Abfall
            double f0 = (variant == 0 ? 96.0 : 84.0) * p;
            var sub = ToneSweep(Math.Min(dur, 1.5), f0, 26.0 / (p > 1.3 ? 1.3 : 1.0), 0.45, 0.004, 0.26 * p, 0, 0);
            Dsp.Saturate(sub, 1.4);
            Dsp.Add(buf, Gain(sub, 1.0), 1.0, 0.0);
            // Mittlerer Körper: bandbegrenztes Rauschen mit abfallender Mittenfrequenz
            var body = NoiseBurst(Math.Min(dur, 1.3), 0.16 * p, 0.003, true, rng);
            Dsp.SweepLowPass(body, 2600, 160, 0.9, 0.45);
            Dsp.Add(buf, Gain(body, 0.72), 1.0, 0.004);
            // Tiefes Rumpeln (braunes Rauschen, lange Hüllkurve)
            var rumble = Dsp.Brown((int)(Math.Min(dur, 1.9) * SR), rng);
            for (int i = 0; i < rumble.Length; i++)
            {
                double t = (double)i / SR;
                rumble[i] *= Math.Min(1.0, t / 0.05) * Math.Exp(-t / (0.42 * p));
            }
            Dsp.Filter(rumble, Dsp.LowPass(160, 0.8));
            Dsp.Add(buf, Gain(rumble, 1.5), 1.0, 0.0);
            // Knackende Trümmer / Nachbeben
            int crackles = (int)(6 * p) + 3;
            for (int c = 0; c < crackles; c++)
            {
                double at = 0.06 + rng.NextDouble() * dur * 0.45;
                var cr = NoiseBurst(0.05, 0.008 + 0.008 * rng.NextDouble(), 0.0008, false, rng);
                Dsp.Filter(cr, Dsp.BandPass(900 + rng.NextDouble() * 2600, 1.2));
                Dsp.Add(buf, cr, 0.22 + 0.25 * rng.NextDouble(), at);
            }
            // Metallisches Nachschwingen bei großen Explosionen
            if (p > 1.2)
            {
                var clang = MetalClang(Math.Min(dur, 1.6), 62.0 + 20.0 * rng.NextDouble(), 0.42, 0.4, rng);
                Dsp.Filter(clang, Dsp.LowPass(1200, 0.8));
                Dsp.Add(buf, Gain(clang, 0.35), 1.0, 0.03);
            }
            Dsp.Saturate(buf, 1.25);
            Dsp.Filter(buf, Dsp.LowPass(9000, 0.7));
            var wet = Dsp.ReverbMono(buf, 0.5, 0.45, 0.16 + 0.08 * (p - 1.0), 0.9);
            return Finish(wet, 0.95);
        }

        public static double[] ExplosionTrooper(Random rng, int variant)
        {
            double dur = 0.6;
            var buf = Dsp.Buf(dur);
            var thump = ToneSweep(0.4, variant == 0 ? 165 : 190, 58, 0.5, 0.002, 0.075, 0, 0);
            Dsp.Saturate(thump, 1.2);
            Dsp.Add(buf, Gain(thump, 0.9), 1.0, 0.0);
            var puff = NoiseBurst(0.45, 0.07, 0.001, false, rng);
            Dsp.SweepLowPass(puff, 3600, 450, 0.8, 0.5);
            Dsp.Add(buf, Gain(puff, 0.65), 1.0, 0.0);
            var debris = NoiseBurst(0.2, 0.04, 0.002, false, rng);
            Dsp.Filter(debris, Dsp.BandPass(2400, 1.3));
            Dsp.Add(buf, Gain(debris, 0.25), 1.0, 0.05);
            return Finish(Dsp.ReverbMono(buf, 0.35, 0.4, 0.14, 0.92), 0.88);
        }

        public static double[] ExplosionAtSt(Random rng, int variant)
        {
            return ExplosionHeavy(rng, 1.05, 1.0, variant);
        }

        static double[] CollapseGroan(Random rng, double dur)
        {
            int n = (int)(dur * SR);
            var d = new double[n];
            double ph = 0, ph2 = 0, ph3 = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double k = Dsp.Clamp(t / dur, 0, 1);
                double f = Dsp.Lerp(92.0, 38.0, Math.Pow(k, 0.7)) * (1.0 + 0.025 * Math.Sin(Dsp.TWO_PI * 13.0 * t));
                ph += f / SR; ph2 += f * 1.47 / SR; ph3 += f * 2.11 / SR;
                double env = Math.Min(1.0, t / 0.12) * Math.Pow(1.0 - k, 0.8);
                double wob = 0.55 + 0.45 * Math.Sin(Dsp.TWO_PI * (7.0 + 3.0 * k) * t);
                d[i] = (Dsp.Saw(ph) * 0.5 + Dsp.Saw(ph2) * 0.35 + Dsp.Saw(ph3) * 0.22) * env * wob;
            }
            Dsp.Filter(d, Dsp.LowPass(520, 1.0));
            Dsp.Filter(d, Dsp.HighPass(28, 0.8));
            // Metallisches Knirschen
            for (int c = 0; c < 9; c++)
            {
                double at = 0.1 + rng.NextDouble() * Math.Max(0.1, dur - 0.5);
                var cl = MetalClang(0.4, 90 + 130 * rng.NextDouble(), 0.12, 0.5, rng);
                Dsp.Filter(cl, Dsp.LowPass(1600, 0.8));
                Dsp.Add(d, cl, 0.28 + 0.2 * rng.NextDouble(), at);
            }
            return d;
        }

        public static double[] ExplosionAtAtDeath(Random rng, int variant)
        {
            // Mehrstufige Explosion, synchron zu CombatFX.play_death (Sekundärbursts bei 0.08/0.20/0.32/0.45 s).
            double dur = 3.0;
            var buf = Dsp.Buf(dur);
            double[] main = ExplosionHeavy(rng, 2.0, 1.65, variant);
            Dsp.Add(buf, Gain(main, 1.0), 1.0, 0.0);
            double[] secTimes = { 0.08, 0.20, 0.32, 0.45 };
            for (int i = 0; i < secTimes.Length; i++)
            {
                var sec = ExplosionHeavy(rng, 1.15, 1.15 + 0.08 * i, (variant + i) % 2);
                Dsp.Add(buf, Gain(sec, 0.62 - 0.05 * i), 1.0, secTimes[i]);
            }
            var groan = CollapseGroan(rng, 2.1);
            Dsp.Add(buf, Gain(groan, 0.7), 1.0, 0.38);
            var crash = NoiseBurst(1.2, 0.35, 0.03, true, rng);
            Dsp.SweepLowPass(crash, 3200, 220, 0.8, 0.5);
            Dsp.Add(buf, Gain(crash, 0.5), 1.0, 0.72);
            Dsp.Saturate(buf, 1.15);
            return Finish(Dsp.ReverbMono(buf, 0.55, 0.4, 0.2, 0.9), 0.96);
        }

        public static double[] ExplosionAtAtSecondary(Random rng, int variant)
        {
            return ExplosionHeavy(rng, 1.35, 1.35, variant);
        }

        public static double[] ExplosionAtAtCollapse(Random rng)
        {
            var d = CollapseGroan(rng, 1.9);
            var crash = NoiseBurst(1.3, 0.35, 0.05, true, rng);
            Dsp.SweepLowPass(crash, 2800, 200, 0.8, 0.5);
            Dsp.Add(d, Gain(crash, 0.6), 1.0, 0.25);
            return Finish(Dsp.ReverbMono(d, 0.45, 0.4, 0.16, 0.9), 0.88);
        }

        public static double[] ExplosionArtillery(Random rng, int variant)
        {
            return ExplosionHeavy(rng, 1.7, 1.3, variant);
        }

        // =================================================================== GEGNER

        public static double[] StepSnow(Random rng, int variant)
        {
            double dur = 0.26;
            double crunchF = 1200 + 190 * variant;
            int n = (int)(dur * SR);
            var buf = new double[n];
            // Knirschender Schnee: 3 körnige Rauschimpulse
            int grains = 3 + (variant % 2);
            for (int g = 0; g < grains; g++)
            {
                double at = 0.004 + g * (0.028 + 0.008 * rng.NextDouble());
                var gr = NoiseBurst(0.07, 0.016 + 0.006 * rng.NextDouble(), 0.002, false, rng);
                Dsp.Filter(gr, Dsp.BandPass(crunchF + 380 * rng.NextDouble(), 1.1));
                Dsp.Add(buf, gr, 0.7 - 0.12 * g, at);
            }
            var air = NoiseBurst(0.2, 0.05, 0.01, true, rng);
            Dsp.Filter(air, Dsp.BandPass(crunchF * 0.7, 0.8));
            Dsp.Add(buf, Gain(air, 0.45), 1.0, 0.0);
            var thump = ToneSweep(0.14, 125, 62, 0.5, 0.002, 0.035, 0, 0);
            Dsp.Add(buf, Gain(thump, 0.5), 1.0, 0.0);
            Dsp.Filter(buf, Dsp.HighPass(110, 0.7));
            return Finish(buf, 0.8);
        }

        public static double[] ArmorClank(Random rng, int variant)
        {
            double dur = 0.2;
            var a = MetalClang(0.18, variant == 0 ? 540.0 : 690.0, 0.03, 0.55, rng);
            Dsp.Filter(a, Dsp.HighPass(350, 0.7));
            var b = MetalClang(0.16, variant == 0 ? 760.0 : 610.0, 0.025, 0.5, rng);
            var buf = Dsp.Buf(dur);
            Dsp.Add(buf, Gain(a, 0.6), 1.0, 0.0);
            Dsp.Add(buf, Gain(b, 0.4), 1.0, 0.045);
            var rustle = NoiseBurst(0.16, 0.04, 0.01, false, rng);
            Dsp.Filter(rustle, Dsp.BandPass(2200, 0.9));
            Dsp.Add(buf, Gain(rustle, 0.3), 1.0, 0.0);
            return Finish(buf, 0.78);
        }

        public static double[] StepAtSt(Random rng, int variant)
        {
            double dur = 0.62;
            var buf = Dsp.Buf(dur);
            var thump = ToneSweep(0.45, variant == 0 ? 82 : 74, 30, 0.5, 0.003, 0.13, 0, 0);
            Dsp.Saturate(thump, 1.3);
            Dsp.Add(buf, Gain(thump, 0.95), 1.0, 0.0);
            var crunch = NoiseBurst(0.34, 0.07, 0.006, true, rng);
            Dsp.Filter(crunch, Dsp.BandPass(1500, 0.7));
            Dsp.Add(buf, Gain(crunch, 0.6), 1.0, 0.0);
            var clank = MetalClang(0.45, variant == 0 ? 165.0 : 148.0, 0.10, 0.5, rng);
            Dsp.Filter(clank, Dsp.LowPass(1700, 0.8));
            Dsp.Add(buf, Gain(clank, 0.5), 1.0, 0.01);
            var servo = ToneSweep(0.16, 340, 250, 0.6, 0.01, 0.05, 0, 2);
            Dsp.Add(buf, Gain(servo, 0.16), 1.0, 0.03);
            return Finish(Dsp.ReverbMono(buf, 0.32, 0.45, 0.12, 0.93), 0.9);
        }

        public static double[] StepAtAt(Random rng, int variant)
        {
            double dur = 1.35;
            var buf = Dsp.Buf(dur);
            var sub = ToneSweep(1.1, variant == 0 ? 58 : 52, 19, 0.42, 0.005, 0.36, 0, 0);
            Dsp.Saturate(sub, 1.6);
            Dsp.Add(buf, Gain(sub, 1.0), 1.0, 0.0);
            var crunch = NoiseBurst(0.8, 0.16, 0.012, true, rng);
            Dsp.SweepLowPass(crunch, 1900, 220, 0.8, 0.5);
            Dsp.Add(buf, Gain(crunch, 0.62), 1.0, 0.0);
            var res = MetalClang(1.1, variant == 0 ? 68.0 : 61.0, 0.42, 0.35, rng);
            Dsp.Filter(res, Dsp.LowPass(900, 0.8));
            Dsp.Add(buf, Gain(res, 0.55), 1.0, 0.0);
            var hydraulic = ToneSweep(0.35, 190, 120, 0.6, 0.02, 0.11, 0, 2);
            Dsp.Add(buf, Gain(hydraulic, 0.16), 1.0, 0.05);
            return Finish(Dsp.ReverbMono(buf, 0.45, 0.5, 0.16, 0.92), 0.94);
        }

        public static double[] EnemyDeathTrooper(Random rng, int variant)
        {
            double dur = 0.78;
            var buf = Dsp.Buf(dur);
            var fall = ToneSweep(0.4, 140, 52, 0.5, 0.002, 0.08, 0, 0);
            Dsp.Add(buf, Gain(fall, 0.8), 1.0, 0.0);
            var snow = NoiseBurst(0.4, 0.09, 0.006, true, rng);
            Dsp.Filter(snow, Dsp.BandPass(1400, 0.7));
            Dsp.Add(buf, Gain(snow, 0.55), 1.0, 0.02);
            // Rüstungsteile schlagen auf (mehrere helle Klappern)
            double t = 0.05;
            for (int c = 0; c < 5; c++)
            {
                var cl = MetalClang(0.2, 380 + 240 * rng.NextDouble(), 0.035, 0.6, rng);
                Dsp.Filter(cl, Dsp.HighPass(300, 0.7));
                Dsp.Add(buf, cl, 0.4 - 0.05 * c, t);
                t += 0.055 + 0.05 * rng.NextDouble();
            }
            return Finish(Dsp.ReverbMono(buf, 0.3, 0.45, 0.1, 0.94), 0.84);
        }

        public static double[] EnemyDeathAtSt(Random rng, int variant)
        {
            double dur = 1.25;
            var buf = Dsp.Buf(dur);
            var main = ExplosionHeavy(rng, 0.95, 1.0, variant);
            Dsp.Add(buf, Gain(main, 0.9), 1.0, 0.0);
            var crash = CollapseGroan(rng, 0.8);
            Dsp.Add(buf, Gain(crash, 0.5), 1.0, 0.12);
            var sec = ExplosionHeavy(rng, 0.6, 0.8, (variant + 1) % 2);
            Dsp.Add(buf, Gain(sec, 0.4), 1.0, 0.09);
            return Finish(Dsp.ReverbMono(buf, 0.45, 0.4, 0.16, 0.9), 0.93);
        }

        public static double[] EnemyDeathAtAt(Random rng, int variant)
        {
            return ExplosionAtAtDeath(rng, variant);
        }

        // =====================================================================
        //  Erweiterung Kampfsystem-Overhaul: Fähigkeiten, Schilde, Techniker,
        //  Späher, Bossphasen und Synergie-Rückmeldung.
        // =====================================================================

        // Ahsoka – Doppelklingenwirbel: zwei schnelle Klingenbögen (hoch) + tiefes Brummen.
        public static double[] AbilityWhirl(Random rng)
        {
            double dur = 0.85;
            var buf = Dsp.Buf(dur);
            for (int i = 0; i < 3; i++)
            {
                var whoosh = NoiseBurst(0.24, 0.09, 0.035, false, rng);
                Dsp.Filter(whoosh, Dsp.BandPass(i % 2 == 0 ? 2100 : 2600, 1.3));
                Dsp.Add(buf, Gain(whoosh, 0.85), 1.0, 0.02 + 0.15 * i);
                var hum = ToneSweep(0.22, i % 2 == 0 ? 330 : 262, i % 2 == 0 ? 180 : 150, 0.6, 0.02, 0.07, 0, 1);
                Dsp.Add(buf, Gain(hum, 0.55), 1.0, 0.03 + 0.15 * i);
            }
            var low = ToneSweep(0.6, 96, 70, 0.7, 0.04, 0.22, 0, 0);
            Dsp.Add(buf, Gain(low, 0.45), 1.0, 0.0);
            return Finish(Dsp.ReverbMono(buf, 0.25, 0.5, 0.12, 0.95), 0.86);
        }

        // Anakin – Machtstoß: tiefe Druckwelle mit kurzem Aufbau.
        public static double[] AbilityForcePush(Random rng)
        {
            double dur = 0.9;
            var buf = Dsp.Buf(dur);
            var boom = ToneSweep(0.55, 92, 34, 0.45, 0.006, 0.16, 0, 0);
            Dsp.Add(buf, Gain(boom, 1.0), 1.0, 0.03);
            var air = NoiseBurst(0.5, 0.14, 0.03, true, rng);
            Dsp.Filter(air, Dsp.LowPass(520, 0.9));
            Dsp.Add(buf, Gain(air, 0.75), 1.0, 0.03);
            var shimmer = Bell(0.5, 220, 0.16, 0.01, new[] { 1.0, 0.45, 0.2 });
            Dsp.Add(buf, Gain(shimmer, 0.22), 1.0, 0.02);
            return Finish(Dsp.ReverbMono(buf, 0.35, 0.45, 0.16, 0.92), 0.9);
        }

        // 501st – Präzisionssalve: fünf scharfe, hoch gestimmte Blasterschüsse.
        public static double[] AbilityPrecisionSalvo(Random rng)
        {
            double dur = 1.05;
            var buf = Dsp.Buf(dur);
            for (int i = 0; i < 5; i++)
            {
                var snap = ToneSweep(0.11, 1500 + 90 * i, 320, 0.4, 0.001, 0.035, 0, 1);
                Dsp.Add(buf, Gain(snap, 0.8), 1.0, 0.015 + 0.145 * i);
                var puff = NoiseBurst(0.09, 0.025, 0.002, false, rng);
                Dsp.Filter(puff, Dsp.HighPass(1400, 0.7));
                Dsp.Add(buf, Gain(puff, 0.5), 1.0, 0.015 + 0.145 * i);
            }
            return Finish(Dsp.ReverbMono(buf, 0.2, 0.5, 0.1, 0.95), 0.82);
        }

        // 212th – Ionen-EMP: Aufladen, dann elektrische Entladung mit Nachhall.
        public static double[] AbilityIonEmp(Random rng)
        {
            double dur = 1.15;
            var buf = Dsp.Buf(dur);
            var charge = ToneSweep(0.22, 180, 920, 0.8, 0.05, 0.5, 0, 1);
            Dsp.Add(buf, Gain(charge, 0.5), 1.0, 0.0);
            var zap = NoiseBurst(0.35, 0.07, 0.002, false, rng);
            Dsp.Filter(zap, Dsp.BandPass(2400, 0.8));
            Dsp.Add(buf, Gain(zap, 0.95), 1.0, 0.2);
            var thump = ToneSweep(0.45, 110, 42, 0.5, 0.004, 0.12, 0, 0);
            Dsp.Add(buf, Gain(thump, 0.85), 1.0, 0.2);
            for (int i = 0; i < 4; i++)
            {
                var crack = NoiseBurst(0.05, 0.012, 0.001, false, rng);
                Dsp.Filter(crack, Dsp.HighPass(3000, 0.8));
                Dsp.Add(buf, Gain(crack, 0.5), 1.0, 0.26 + 0.09 * i + 0.02 * rng.NextDouble());
            }
            return Finish(Dsp.ReverbMono(buf, 0.3, 0.4, 0.14, 0.94), 0.9);
        }

        // Kurzer heller Ping, wenn eine Spezialfähigkeit wieder bereit ist.
        public static double[] AbilityReady(Random rng)
        {
            double dur = 0.34;
            var buf = Dsp.Buf(dur);
            Dsp.Add(buf, Gain(Bell(0.3, 880, 0.09, 0.004, new[] { 1.0, 0.4, 0.15 }), 0.8), 1.0, 0.0);
            Dsp.Add(buf, Gain(Bell(0.3, 1320, 0.07, 0.004, new[] { 1.0, 0.3 }), 0.35), 1.0, 0.055);
            return Finish(buf, 0.62);
        }

        // Treffer auf einen Energieschild: heller, metallisch verzerrter Abpraller.
        public static double[] HitShield(Random rng, int variant)
        {
            double dur = 0.26;
            var buf = Dsp.Buf(dur);
            var zap = ToneSweep(0.16, variant == 0 ? 980 : 1240, 420, 0.5, 0.001, 0.05, 0, 1);
            Dsp.Add(buf, Gain(zap, 0.8), 1.0, 0.0);
            var ring = MetalClang(0.18, 640 + 120 * variant, 0.03, 0.5, rng);
            Dsp.Add(buf, Gain(ring, 0.4), 1.0, 0.01);
            var fizz = NoiseBurst(0.12, 0.03, 0.002, false, rng);
            Dsp.Filter(fizz, Dsp.HighPass(2600, 0.8));
            Dsp.Add(buf, Gain(fizz, 0.35), 1.0, 0.02);
            return Finish(buf, 0.78);
        }

        // Schild aktiviert sich: aufsteigendes Energiesummen.
        public static double[] ShieldActivate(Random rng)
        {
            double dur = 0.6;
            var buf = Dsp.Buf(dur);
            var up = ToneSweep(0.5, 120, 520, 0.8, 0.06, 0.28, 0, 1);
            Dsp.Add(buf, Gain(up, 0.6), 1.0, 0.0);
            var air = NoiseBurst(0.45, 0.2, 0.08, false, rng);
            Dsp.Filter(air, Dsp.BandPass(1800, 1.1));
            Dsp.Add(buf, Gain(air, 0.35), 1.0, 0.02);
            return Finish(Dsp.ReverbMono(buf, 0.2, 0.5, 0.1, 0.95), 0.72);
        }

        // Schild überlastet: Knall, Funkenschlag und abwärts laufende Entladung.
        public static double[] ShieldOverload(Random rng)
        {
            double dur = 0.8;
            var buf = Dsp.Buf(dur);
            var pop = NoiseBurst(0.12, 0.03, 0.001, false, rng);
            Dsp.Filter(pop, Dsp.HighPass(900, 0.8));
            Dsp.Add(buf, Gain(pop, 0.9), 1.0, 0.0);
            var down = ToneSweep(0.6, 680, 90, 0.5, 0.004, 0.22, 0, 1);
            Dsp.Add(buf, Gain(down, 0.8), 1.0, 0.02);
            for (int i = 0; i < 5; i++)
            {
                var c = NoiseBurst(0.05, 0.014, 0.001, false, rng);
                Dsp.Filter(c, Dsp.BandPass(2200 + 300 * i, 0.9));
                Dsp.Add(buf, Gain(c, 0.45), 1.0, 0.08 + 0.08 * i + 0.02 * rng.NextDouble());
            }
            return Finish(Dsp.ReverbMono(buf, 0.25, 0.45, 0.12, 0.94), 0.86);
        }

        // Späher-Ausweichbewegung: kurzer, heller Schneewisch.
        public static double[] ScoutDash(Random rng)
        {
            double dur = 0.36;
            var buf = Dsp.Buf(dur);
            var air = NoiseBurst(0.3, 0.08, 0.03, false, rng);
            Dsp.Filter(air, Dsp.BandPass(1500, 0.9));
            Dsp.Add(buf, Gain(air, 0.8), 1.0, 0.0);
            var chirp = ToneSweep(0.14, 720, 460, 0.6, 0.01, 0.05, 0, 1);
            Dsp.Add(buf, Gain(chirp, 0.28), 1.0, 0.02);
            return Finish(buf, 0.7);
        }

        // Tod eines Spähers: leichter Aufprall statt schwerer Explosion.
        public static double[] EnemyDeathScout(Random rng, int variant)
        {
            double dur = 0.5;
            var buf = Dsp.Buf(dur);
            var puff = NoiseBurst(0.22, 0.05, 0.004, true, rng);
            Dsp.Filter(puff, Dsp.LowPass(1200, 0.8));
            Dsp.Add(buf, Gain(puff, 0.85), 1.0, 0.0);
            var fall = ToneSweep(0.26, 190, 70, 0.5, 0.003, 0.07, 0, 0);
            Dsp.Add(buf, Gain(fall, 0.55), 1.0, 0.01);
            var clank = MetalClang(0.16, 520 + 140 * variant, 0.03, 0.5, rng);
            Dsp.Add(buf, Gain(clank, 0.3), 1.0, 0.06);
            return Finish(Dsp.ReverbMono(buf, 0.2, 0.5, 0.08, 0.96), 0.74);
        }

        // Schweiß-/Reparaturgeräusch: kurzes Zischen mit Funkenschlag (wiederholbar).
        public static double[] RepairWeld(Random rng)
        {
            double dur = 0.42;
            var buf = Dsp.Buf(dur);
            var hiss = NoiseBurst(0.4, 0.16, 0.02, false, rng);
            Dsp.Filter(hiss, Dsp.BandPass(3200, 0.9));
            Dsp.Add(buf, Gain(hiss, 0.8), 1.0, 0.0);
            for (int i = 0; i < 4; i++)
            {
                var s = NoiseBurst(0.035, 0.01, 0.001, false, rng);
                Dsp.Filter(s, Dsp.HighPass(4200, 0.8));
                Dsp.Add(buf, Gain(s, 0.55), 1.0, 0.03 + 0.085 * i + 0.02 * rng.NextDouble());
            }
            var hum = ToneSweep(0.36, 150, 140, 0.8, 0.03, 0.2, 0, 1);
            Dsp.Add(buf, Gain(hum, 0.22), 1.0, 0.0);
            return Finish(buf, 0.66);
        }

        // Bossphase 2: Verteidigungssystem fährt hoch (tiefes Aufladen + Schildimpuls).
        public static double[] BossPhaseShield(Random rng)
        {
            double dur = 1.6;
            var buf = Dsp.Buf(dur);
            var charge = ToneSweep(1.1, 55, 260, 0.9, 0.2, 0.6, 0, 0);
            Dsp.Add(buf, Gain(charge, 0.8), 1.0, 0.0);
            var pulse = ToneSweep(0.5, 420, 180, 0.6, 0.01, 0.16, 0, 1);
            Dsp.Add(buf, Gain(pulse, 0.5), 1.0, 0.95);
            var air = NoiseBurst(0.9, 0.4, 0.2, true, rng);
            Dsp.Filter(air, Dsp.BandPass(900, 0.8));
            Dsp.Add(buf, Gain(air, 0.35), 1.0, 0.1);
            return Finish(Dsp.ReverbMono(buf, 0.4, 0.4, 0.18, 0.92), 0.86);
        }

        // Bossphase 3: kritischer Zustand (Warnsignal, Stahlstöhnen, Rauchzischen).
        public static double[] BossPhaseCritical(Random rng)
        {
            double dur = 1.5;
            var buf = Dsp.Buf(dur);
            for (int i = 0; i < 3; i++)
            {
                var alarm = Bell(0.28, i % 2 == 0 ? 392 : 311, 0.12, 0.006, new[] { 1.0, 0.5, 0.25 });
                Dsp.Add(buf, Gain(alarm, 0.5), 1.0, 0.05 + 0.24 * i);
            }
            var groan = MetalClang(0.9, 120, 0.35, 0.4, rng);
            Dsp.Add(buf, Gain(groan, 0.6), 1.0, 0.12);
            var hiss = NoiseBurst(0.7, 0.3, 0.08, false, rng);
            Dsp.Filter(hiss, Dsp.BandPass(2600, 0.8));
            Dsp.Add(buf, Gain(hiss, 0.4), 1.0, 0.4);
            return Finish(Dsp.ReverbMono(buf, 0.35, 0.45, 0.15, 0.93), 0.88);
        }

        // Boss-Zerstörung: schwere Detonation mitNachbeben und einstürzendem Metall.
        public static double[] BossDestroy(Random rng)
        {
            double dur = 2.8;
            var buf = Dsp.Buf(dur);
            var main = ExplosionHeavy(rng, 1.6, 1.0, 0);
            Dsp.Add(buf, Gain(main, 1.0), 1.0, 0.0);
            var crash = CollapseGroan(rng, 1.6);
            Dsp.Add(buf, Gain(crash, 0.65), 1.0, 0.25);
            var second = ExplosionHeavy(rng, 1.2, 0.9, 1);
            Dsp.Add(buf, Gain(second, 0.6), 1.0, 0.55);
            var third = ExplosionHeavy(rng, 0.9, 0.8, 0);
            Dsp.Add(buf, Gain(third, 0.45), 1.0, 1.15);
            var ring = ToneSweep(1.4, 70, 28, 0.5, 0.05, 0.5, 0, 0);
            Dsp.Add(buf, Gain(ring, 0.6), 1.0, 0.0);
            return Finish(Dsp.ReverbMono(buf, 0.5, 0.4, 0.2, 0.9), 0.94);
        }

        // Synergie aktiviert: warmes, kurzes Zwei-Ton-Signal.
        public static double[] EventSynergy(Random rng)
        {
            double dur = 0.8;
            var buf = Dsp.Buf(dur);
            Dsp.Add(buf, Gain(Bell(0.6, 523.25, 0.2, 0.01, new[] { 1.0, 0.4, 0.15 }), 0.6), 1.0, 0.0);
            Dsp.Add(buf, Gain(Bell(0.6, 783.99, 0.24, 0.01, new[] { 1.0, 0.4, 0.15 }), 0.55), 1.0, 0.11);
            return Finish(Dsp.ReverbMono(buf, 0.25, 0.5, 0.14, 0.94), 0.62);
        }
    }
}
