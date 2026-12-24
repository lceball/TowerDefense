// Star Fight – prozeduraler Audio-Synthesizer (DSP-Bausteine).
// Läuft lokal mit dem .NET-Framework-Compiler (csc, C# 5). Keine externen Abhängigkeiten.
using System;
using System.Collections.Generic;
using System.IO;

namespace AudioSynth
{
    /// <summary>Stereo-Signalbuffer (double, Sample-Rate 44100 Hz).</summary>
    public class Stereo
    {
        public double[] L;
        public double[] R;
        public Stereo(int n) { L = new double[n]; R = new double[n]; }
        public int N { get { return L.Length; } }
    }

    public static class Dsp
    {
        public const double SR = 44100.0;
        public const double TWO_PI = Math.PI * 2.0;

        public static double[] Buf(double seconds)
        {
            return new double[Math.Max(1, (int)Math.Ceiling(seconds * SR))];
        }

        public static double[] BufN(int n) { return new double[n]; }

        public static double Clamp(double x, double lo, double hi) { return x < lo ? lo : (x > hi ? hi : x); }
        public static double Lerp(double a, double b, double t) { return a + (b - a) * t; }
        public static double Smooth(double t) { t = Clamp(t, 0.0, 1.0); return t * t * (3.0 - 2.0 * t); }
        public static double Midi(double note) { return 440.0 * Math.Pow(2.0, (note - 69.0) / 12.0); }
        public static double Db(double db) { return Math.Pow(10.0, db / 20.0); }

        // --- Rauschen -------------------------------------------------------------

        public static double[] White(int n, Random rng)
        {
            var d = new double[n];
            for (int i = 0; i < n; i++) d[i] = rng.NextDouble() * 2.0 - 1.0;
            return d;
        }

        /// <summary>Pinkfarbenes Rauschen (Paul Kellet).</summary>
        public static double[] Pink(int n, Random rng)
        {
            var d = new double[n];
            double b0 = 0, b1 = 0, b2 = 0, b3 = 0, b4 = 0, b5 = 0, b6 = 0;
            for (int i = 0; i < n; i++)
            {
                double w = rng.NextDouble() * 2.0 - 1.0;
                b0 = 0.99886 * b0 + w * 0.0555179;
                b1 = 0.99332 * b1 + w * 0.0750759;
                b2 = 0.96900 * b2 + w * 0.1538520;
                b3 = 0.86650 * b3 + w * 0.3104856;
                b4 = 0.55000 * b4 + w * 0.5329522;
                b5 = -0.7616 * b5 - w * 0.0168980;
                double p = b0 + b1 + b2 + b3 + b4 + b5 + b6 + w * 0.5362;
                b6 = w * 0.115926;
                d[i] = p * 0.11;
            }
            return d;
        }

        /// <summary>Braunes (rotfarbenes) Rauschen: tiefe Rumpelanteile.</summary>
        public static double[] Brown(int n, Random rng)
        {
            var d = new double[n];
            double acc = 0.0;
            for (int i = 0; i < n; i++)
            {
                acc = acc * 0.9965 + (rng.NextDouble() * 2.0 - 1.0) * 0.06;
                d[i] = acc;
            }
            return d;
        }

        // --- Biquad-Filter (RBJ-Kochbuch) ----------------------------------------

        public class Biquad
        {
            double b0 = 1, b1, b2, a1, a2;
            double z1, z2;
            double ic1, ic2; // Transposed Direct Form II Zustände
            public Biquad(double B0, double B1, double B2, double A0, double A1, double A2)
            {
                b0 = B0 / A0; b1 = B1 / A0; b2 = B2 / A0; a1 = A1 / A0; a2 = A2 / A0;
            }
            public double Tick(double x)
            {
                double y = b0 * x + ic1;
                ic1 = b1 * x - a1 * y + ic2;
                ic2 = b2 * x - a2 * y;
                return y;
            }
            public void Process(double[] d)
            {
                for (int i = 0; i < d.Length; i++) d[i] = Tick(d[i]);
            }
            public void Reset() { ic1 = 0; ic2 = 0; }
        }

        public static Biquad LowPass(double freq, double q)
        {
            freq = Clamp(freq, 10.0, SR * 0.47);
            double w0 = TWO_PI * freq / SR, cs = Math.Cos(w0), sn = Math.Sin(w0);
            double alpha = sn / (2.0 * Math.Max(0.05, q));
            return new Biquad((1 - cs) * 0.5, 1 - cs, (1 - cs) * 0.5, 1 + alpha, -2 * cs, 1 - alpha);
        }
        public static Biquad HighPass(double freq, double q)
        {
            freq = Clamp(freq, 10.0, SR * 0.47);
            double w0 = TWO_PI * freq / SR, cs = Math.Cos(w0), sn = Math.Sin(w0);
            double alpha = sn / (2.0 * Math.Max(0.05, q));
            return new Biquad((1 + cs) * 0.5, -(1 + cs), (1 + cs) * 0.5, 1 + alpha, -2 * cs, 1 - alpha);
        }
        public static Biquad BandPass(double freq, double q)
        {
            freq = Clamp(freq, 10.0, SR * 0.47);
            double w0 = TWO_PI * freq / SR, cs = Math.Cos(w0), sn = Math.Sin(w0);
            double alpha = sn / (2.0 * Math.Max(0.05, q));
            return new Biquad(alpha, 0, -alpha, 1 + alpha, -2 * cs, 1 - alpha);
        }
        public static Biquad Peak(double freq, double q, double gainDb)
        {
            freq = Clamp(freq, 10.0, SR * 0.47);
            double A = Math.Pow(10.0, gainDb / 40.0);
            double w0 = TWO_PI * freq / SR, cs = Math.Cos(w0), sn = Math.Sin(w0);
            double alpha = sn / (2.0 * Math.Max(0.05, q));
            return new Biquad(1 + alpha * A, -2 * cs, 1 - alpha * A, 1 + alpha / A, -2 * cs, 1 - alpha / A);
        }
        public static Biquad LowShelf(double freq, double gainDb)
        {
            freq = Clamp(freq, 10.0, SR * 0.47);
            double A = Math.Pow(10.0, gainDb / 40.0);
            double w0 = TWO_PI * freq / SR, cs = Math.Cos(w0), sn = Math.Sin(w0);
            double alpha = sn / 2.0 * Math.Sqrt(2.0);
            double twoSqrtAAlpha = 2.0 * Math.Sqrt(A) * alpha;
            return new Biquad(A * ((A + 1) - (A - 1) * cs + twoSqrtAAlpha),
                2 * A * ((A - 1) - (A + 1) * cs),
                A * ((A + 1) - (A - 1) * cs - twoSqrtAAlpha),
                (A + 1) + (A - 1) * cs + twoSqrtAAlpha,
                -2 * ((A - 1) + (A + 1) * cs),
                (A + 1) + (A - 1) * cs - twoSqrtAAlpha);
        }
        public static Biquad HighShelf(double freq, double gainDb)
        {
            freq = Clamp(freq, 10.0, SR * 0.47);
            double A = Math.Pow(10.0, gainDb / 40.0);
            double w0 = TWO_PI * freq / SR, cs = Math.Cos(w0), sn = Math.Sin(w0);
            double alpha = sn / 2.0 * Math.Sqrt(2.0);
            double twoSqrtAAlpha = 2.0 * Math.Sqrt(A) * alpha;
            return new Biquad(A * ((A + 1) + (A - 1) * cs + twoSqrtAAlpha),
                -2 * A * ((A - 1) + (A + 1) * cs),
                A * ((A + 1) + (A - 1) * cs - twoSqrtAAlpha),
                (A + 1) - (A - 1) * cs + twoSqrtAAlpha,
                2 * ((A - 1) - (A + 1) * cs),
                (A + 1) - (A - 1) * cs - twoSqrtAAlpha);
        }

        public static void Filter(double[] d, Biquad f) { f.Process(d); }

        /// <summary>Zeitvarianter Tiefpass (Kaskade aus 2 Biquads, Koeffizienten in Blöcken aktualisiert).</summary>
        public static void SweepLowPass(double[] d, double f0, double f1, double q, double curve)
        {
            int n = d.Length;
            int block = 64;
            Biquad a = LowPass(f0, q), b = LowPass(f0, q);
            for (int s = 0; s < n; s += block)
            {
                double t = (double)s / Math.Max(1, n - 1);
                double k = Math.Pow(t, curve);
                double f = f0 * Math.Pow(f1 / f0, k);
                a = LowPass(f, q); b = LowPass(f, q);
                int e = Math.Min(n, s + block);
                for (int i = s; i < e; i++) d[i] = b.Tick(a.Tick(d[i]));
            }
        }

        public static void SweepBandPass(double[] d, double f0, double f1, double q, double curve)
        {
            int n = d.Length;
            int block = 64;
            Biquad a = BandPass(f0, q);
            for (int s = 0; s < n; s += block)
            {
                double t = (double)s / Math.Max(1, n - 1);
                double k = Math.Pow(t, curve);
                double f = f0 * Math.Pow(f1 / f0, k);
                a = BandPass(f, q);
                int e = Math.Min(n, s + block);
                for (int i = s; i < e; i++) d[i] = a.Tick(d[i]);
            }
        }

        // --- Hüllkurven ------------------------------------------------------------

        public static double ExpEnv(double t, double tau) { return t < 0 ? 0.0 : Math.Exp(-t / Math.Max(1e-6, tau)); }

        /// <summary>ADSR-artige Hüllkurve: Attack (linear), Decay auf Sustain, Release ab gate.</summary>
        public static double Adsr(double t, double attack, double decay, double sustain, double release, double gate)
        {
            if (t < 0) return 0.0;
            if (t < gate)
            {
                if (t < attack) return t / Math.Max(1e-5, attack);
                double k = ExpEnv(t - attack, decay);
                return sustain + (1.0 - sustain) * k;
            }
            double level;
            double tg = gate;
            if (tg < attack) level = tg / Math.Max(1e-5, attack);
            else level = sustain + (1.0 - sustain) * ExpEnv(tg - attack, decay);
            double r = (t - gate) / Math.Max(1e-5, release);
            if (r >= 1.0) return 0.0;
            return level * (1.0 - r) * (1.0 - r);
        }

        /// <summary>Fade ein/aus (Sekunden), linear.</summary>
        public static void FadeEdges(double[] d, double fadeIn, double fadeOut)
        {
            int n = d.Length;
            int fi = Math.Min(n / 2, (int)(fadeIn * SR));
            int fo = Math.Min(n / 2, (int)(fadeOut * SR));
            for (int i = 0; i < fi; i++) d[i] *= (double)i / Math.Max(1, fi);
            for (int i = 0; i < fo; i++) d[n - 1 - i] *= (double)i / Math.Max(1, fo);
        }
        public static void FadeEdgesStereo(Stereo s, double fadeIn, double fadeOut)
        {
            FadeEdges(s.L, fadeIn, fadeOut);
            FadeEdges(s.R, fadeIn, fadeOut);
        }

        // --- Mischen -----------------------------------------------------------------

        public static void Add(double[] dst, double[] src, double gain, double offsetSec)
        {
            int off = (int)Math.Round(offsetSec * SR);
            AddAt(dst, src, gain, off);
        }

        public static void AddAt(double[] dst, double[] src, double gain, int offset)
        {
            int start = Math.Max(0, offset);
            int end = Math.Min(dst.Length, offset + src.Length);
            for (int i = start; i < end; i++) dst[i] += src[i - offset] * gain;
        }

        /// <summary>Fügt ein Mono-Signal mit Equal-Power-Panning in einen Stereo-Buffer ein (pan -1..1).</summary>
        public static void AddPan(Stereo dst, double[] src, double gain, double offsetSec, double pan)
        {
            double p = Clamp(pan, -1.0, 1.0);
            double ang = (p + 1.0) * 0.25 * Math.PI;
            double gl = Math.Cos(ang) * gain * 1.41421356;
            double gr = Math.Sin(ang) * gain * 1.41421356;
            int off = (int)Math.Round(offsetSec * SR);
            int start = Math.Max(0, off);
            int end = Math.Min(dst.N, off + src.Length);
            for (int i = start; i < end; i++)
            {
                double v = src[i - off];
                dst.L[i] += v * gl;
                dst.R[i] += v * gr;
            }
        }

        // --- Klangerzeuger -----------------------------------------------------------

        /// <summary>Sinuston mit exponentiell abfallender Hüllkurve und optionalem Pitch-Sweep.</summary>
        public static double[] SineSweep(double dur, double f0, double f1, double curve, double tau, double attack)
        {
            int n = (int)(dur * SR);
            var d = new double[n];
            double ph = 0.0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double k = Math.Pow(Clamp(t / dur, 0, 1), curve);
                double f = f0 * Math.Pow(f1 / f0, k);
                ph += TWO_PI * f / SR;
                double env = (attack > 0 ? Math.Min(1.0, t / attack) : 1.0) * (tau > 0 ? Math.Exp(-t / tau) : 1.0);
                d[i] = Math.Sin(ph) * env;
            }
            return d;
        }

        /// <summary>Naives Sägezahn-Oszillator mit Amplituden- und Frequenzarray (für kurze Klänge).</summary>
        public static double Saw(double phase) { return 2.0 * (phase - Math.Floor(phase + 0.5)); }
        public static double Square(double phase) { return (phase - Math.Floor(phase)) < 0.5 ? 1.0 : -1.0; }
        public static double Tri(double phase) { double p = phase - Math.Floor(phase); return 4.0 * Math.Abs(p - 0.5) - 1.0; }

        /// <summary>Additive bandbegrenzte Sägezahnwelle (erste `harm` Harmonische, sanfter Abfall).</summary>
        public static double BandSaw(double phase, double freq, int harm)
        {
            double v = 0.0;
            double maxH = Math.Min(harm, Math.Floor(SR * 0.45 / Math.Max(20.0, freq)));
            int h = (int)Math.Max(1, maxH);
            for (int k = 1; k <= h; k++)
            {
                double a = 1.0 / k;
                if (k > 12) a *= Math.Exp(-(k - 12) * 0.18);
                v += Math.Sin(TWO_PI * phase * k) * a;
            }
            return v * 0.55;
        }

        // --- Nachbearbeitung -----------------------------------------------------------

        public static double Peak(double[] d)
        {
            double p = 0.0;
            for (int i = 0; i < d.Length; i++) { double a = Math.Abs(d[i]); if (a > p) p = a; }
            return p;
        }
        public static double Rms(double[] d)
        {
            double s = 0.0;
            for (int i = 0; i < d.Length; i++) s += d[i] * d[i];
            return Math.Sqrt(s / Math.Max(1, d.Length));
        }
        public static double PeakStereo(Stereo s) { return Math.Max(Peak(s.L), Peak(s.R)); }
        public static double RmsStereo(Stereo s) { return Math.Sqrt((Rms(s.L) * Rms(s.L) + Rms(s.R) * Rms(s.R)) * 0.5); }

        /// <summary>Skaliert auf die gewünschte Spitze (linear, z. B. 0.89 ≈ −1 dBFS).</summary>
        public static void Normalize(double[] d, double targetPeak)
        {
            double p = Peak(d);
            if (p < 1e-9) return;
            double g = targetPeak / p;
            for (int i = 0; i < d.Length; i++) d[i] *= g;
        }
        public static void NormalizeStereo(Stereo s, double targetPeak)
        {
            double p = PeakStereo(s);
            if (p < 1e-9) return;
            double g = targetPeak / p;
            for (int i = 0; i < s.N; i++) { s.L[i] *= g; s.R[i] *= g; }
        }

        /// <summary>Weiche Sättigung (tanh), erhält Klang bei hohen Pegeln.</summary>
        public static void Saturate(double[] d, double drive)
        {
            double inv = 1.0 / Math.Tanh(drive);
            for (int i = 0; i < d.Length; i++) d[i] = Math.Tanh(d[i] * drive) * inv;
        }
        public static void SaturateStereo(Stereo s, double drive)
        {
            Saturate(s.L, drive); Saturate(s.R, drive);
        }

        /// <summary>Einfacher Feed-Forward-Kompressor mit weichem Knie (Stereo gekoppelt).</summary>
        public static void CompressStereo(Stereo s, double thresholdDb, double ratio, double attackMs, double releaseMs, double makeupDb)
        {
            double th = Math.Pow(10.0, thresholdDb / 20.0);
            double att = Math.Exp(-1.0 / (SR * attackMs / 1000.0));
            double rel = Math.Exp(-1.0 / (SR * releaseMs / 1000.0));
            double env = 0.0;
            double makeup = Math.Pow(10.0, makeupDb / 20.0);
            for (int i = 0; i < s.N; i++)
            {
                double x = Math.Max(Math.Abs(s.L[i]), Math.Abs(s.R[i]));
                double c = x > env ? att : rel;
                env = c * env + (1.0 - c) * x;
                double gain = 1.0;
                if (env > th)
                {
                    double over = env / th;
                    double gr = Math.Pow(over, 1.0 / ratio - 1.0);
                    gain = gr;
                }
                s.L[i] *= gain * makeup;
                s.R[i] *= gain * makeup;
            }
        }

        /// <summary>Sanfter Brickwall-Limiter (Spitze auf Zielwert, weiche Annäherung).</summary>
        public static void LimitStereo(Stereo s, double ceiling)
        {
            for (int i = 0; i < s.N; i++)
            {
                double pk = Math.Max(Math.Abs(s.L[i]), Math.Abs(s.R[i]));
                if (pk > ceiling)
                {
                    double k = ceiling / pk;
                    // weiche Knie-Kurve: kurz vor der Grenze sanft zusammenschieben
                    s.L[i] *= k; s.R[i] *= k;
                }
            }
        }

        // --- Reverb ---------------------------------------------------------------------

        private class Comb
        {
            double[] buf; int idx; double store; double fb; double damp;
            public Comb(int len, double feedback, double damping) { buf = new double[len]; fb = feedback; damp = damping; }
            public double Tick(double x)
            {
                double y = buf[idx];
                store = y * (1.0 - damp) + store * damp;
                buf[idx] = x + store * fb;
                idx++; if (idx >= buf.Length) idx = 0;
                return y;
            }
        }
        private class Allpass
        {
            double[] buf; int idx; double fb;
            public Allpass(int len, double feedback) { buf = new double[len]; fb = feedback; }
            public double Tick(double x)
            {
                double b = buf[idx];
                double y = -x + b;
                buf[idx] = x + b * fb;
                idx++; if (idx >= buf.Length) idx = 0;
                return y;
            }
        }
        private class FreeverbChannel
        {
            Comb[] combs; Allpass[] allpasses;
            public FreeverbChannel(int spread, double room, double damp)
            {
                int[] combTune = { 1116, 1188, 1277, 1356, 1422, 1491, 1557, 1617 };
                int[] allTune = { 556, 441, 341, 225 };
                combs = new Comb[combTune.Length];
                for (int i = 0; i < combs.Length; i++) combs[i] = new Comb(combTune[i] + spread, room, damp);
                allpasses = new Allpass[allTune.Length];
                for (int i = 0; i < allpasses.Length; i++) allpasses[i] = new Allpass(allTune[i] + spread, 0.5);
            }
            public double Tick(double x)
            {
                double o = 0.0;
                for (int i = 0; i < combs.Length; i++) o += combs[i].Tick(x);
                for (int i = 0; i < allpasses.Length; i++) o = allpasses[i].Tick(o);
                return o;
            }
        }

        /// <summary>Freeverb-artiger Hall (Stereo): room 0..1, damp 0..1, wet = Nassanteil (linear).</summary>
        public static Stereo ReverbStereo(Stereo dry, double room, double damp, double wet, double dryGain)
        {
            var res = new Stereo(dry.N);
            var cl = new FreeverbChannel(0, 0.70 + 0.28 * Clamp(room, 0, 1), 0.20 + 0.5 * Clamp(damp, 0, 1));
            var cr = new FreeverbChannel(23, 0.70 + 0.28 * Clamp(room, 0, 1), 0.20 + 0.5 * Clamp(damp, 0, 1));
            double inScale = 0.015;
            for (int i = 0; i < dry.N; i++)
            {
                double x = (dry.L[i] + dry.R[i]) * 0.5 * inScale;
                res.L[i] = dry.L[i] * dryGain + cl.Tick(x) * wet * 3.0;
                res.R[i] = dry.R[i] * dryGain + cr.Tick(x) * wet * 3.0;
            }
            return res;
        }

        /// <summary>Mono-Hall für Einzelklänge (nutzt den Stereo-Reverb auf Mono-Daten).</summary>
        public static double[] ReverbMono(double[] dry, double room, double damp, double wet, double dryGain)
        {
            var s = new Stereo(dry.Length);
            Array.Copy(dry, s.L, dry.Length);
            Array.Copy(dry, s.R, dry.Length);
            var wetsig = ReverbStereo(s, room, damp, wet, dryGain);
            var d = new double[dry.Length];
            for (int i = 0; i < d.Length; i++) d[i] = (wetsig.L[i] + wetsig.R[i]) * 0.5;
            return d;
        }

        /// <summary>Einfaches Stereo-Delay (Echo) mit Rückkopplung.</summary>
        public static Stereo DelayStereo(Stereo dry, double timeSec, double feedback, double mix, double pingPong)
        {
            var res = new Stereo(dry.N);
            int len = Math.Max(1, (int)(timeSec * SR));
            var bl = new double[len]; var br = new double[len];
            int idx = 0;
            for (int i = 0; i < dry.N; i++)
            {
                double dl = bl[idx], dr = br[idx];
                double inL = dry.L[i] + dl * feedback;
                double inR = dry.R[i] + dr * feedback;
                bl[idx] = Lerp(inL, dr, pingPong);
                br[idx] = Lerp(inR, dl, pingPong);
                res.L[i] = dry.L[i] + dl * mix;
                res.R[i] = dry.R[i] + dr * mix;
                idx++; if (idx >= len) idx = 0;
            }
            return res;
        }

        // --- WAV schreiben -----------------------------------------------------------

        public static void WriteWav(string path, double[] mono, double gain)
        {
            var s = new Stereo(mono.Length);
            Array.Copy(mono, s.L, mono.Length);
            Array.Copy(mono, s.R, mono.Length);
            WriteWavStereo(path, s, gain, true);
        }

        public static void WriteWavStereoMono(string path, double[] mono, double gain)
        {
            WriteWavMono(path, mono, gain);
        }

        public static void WriteWavMono(string path, double[] mono, double gain)
        {
            Directory.CreateDirectory(Path.GetDirectoryName(path));
            using (var fs = new FileStream(path, FileMode.Create, FileAccess.Write))
            using (var bw = new BinaryWriter(fs))
            {
                int n = mono.Length;
                int dataBytes = n * 2;
                bw.Write(new char[] { 'R', 'I', 'F', 'F' });
                bw.Write(36 + dataBytes);
                bw.Write(new char[] { 'W', 'A', 'V', 'E' });
                bw.Write(new char[] { 'f', 'm', 't', ' ' });
                bw.Write(16);
                bw.Write((short)1);      // PCM
                bw.Write((short)1);      // Mono
                bw.Write((int)SR);
                bw.Write((int)(SR * 2));
                bw.Write((short)2);
                bw.Write((short)16);
                bw.Write(new char[] { 'd', 'a', 't', 'a' });
                bw.Write(dataBytes);
                WriteSamples(bw, mono, gain);
            }
        }

        public static void WriteWavStereo(string path, Stereo s, double gain, bool dummy)
        {
            Directory.CreateDirectory(Path.GetDirectoryName(path));
            using (var fs = new FileStream(path, FileMode.Create, FileAccess.Write))
            using (var bw = new BinaryWriter(fs))
            {
                int n = s.N;
                int dataBytes = n * 4;
                bw.Write(new char[] { 'R', 'I', 'F', 'F' });
                bw.Write(36 + dataBytes);
                bw.Write(new char[] { 'W', 'A', 'V', 'E' });
                bw.Write(new char[] { 'f', 'm', 't', ' ' });
                bw.Write(16);
                bw.Write((short)1);
                bw.Write((short)2);
                bw.Write((int)SR);
                bw.Write((int)(SR * 4));
                bw.Write((short)4);
                bw.Write((short)16);
                bw.Write(new char[] { 'd', 'a', 't', 'a' });
                bw.Write(dataBytes);
                var rng = new Random(1234);
                for (int i = 0; i < n; i++)
                {
                    bw.Write(ToPcm16(s.L[i] * gain, rng));
                    bw.Write(ToPcm16(s.R[i] * gain, rng));
                }
            }
        }

        static short ToPcm16(double v, Random rng)
        {
            // TPDF-Dither (1 LSB) vor der Rundung
            double d = (rng.NextDouble() - rng.NextDouble()) / 32768.0;
            double x = (v + d) * 32767.0;
            if (x > 32767.0) x = 32767.0;
            if (x < -32768.0) x = -32768.0;
            return (short)Math.Round(x);
        }

        static void WriteSamples(BinaryWriter bw, double[] mono, double gain)
        {
            var rng = new Random(4321);
            for (int i = 0; i < mono.Length; i++) bw.Write(ToPcm16(mono[i] * gain, rng));
        }

        /// <summary>Schneidet Stille am Ende ab (behält `tail` Sekunden).</summary>
        public static double[] TrimTail(double[] d, double threshold, double tailSec)
        {
            int last = d.Length - 1;
            while (last > 0 && Math.Abs(d[last]) < threshold) last--;
            int end = Math.Min(d.Length, last + 1 + (int)(tailSec * SR));
            var o = new double[end];
            Array.Copy(d, o, end);
            return o;
        }

        public static double[] TrimTailStereoMono(Stereo s, double threshold, double tailSec)
        {
            int last = s.N - 1;
            while (last > 0 && Math.Max(Math.Abs(s.L[last]), Math.Abs(s.R[last])) < threshold) last--;
            int end = Math.Min(s.N, last + 1 + (int)(tailSec * SR));
            var o = new double[end];
            for (int i = 0; i < end; i++) o[i] = (s.L[i] + s.R[i]) * 0.5;
            return o;
        }
    }
}
