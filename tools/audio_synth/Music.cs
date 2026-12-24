// Star Fight – eigene Musikstücke (7 Kompositionen, prozedural synthetisiert).
// Epische Science-Fiction: tiefe Streicher, Blechbläser, Chöre, atmosphärische Synthesizer,
// schwere Perkussion. Alle Themen sind eigenständige Kompositionen (D-Moll-Familie).
using System;
using System.Collections.Generic;

namespace AudioSynth
{
    public static class Music
    {
        const double SR = Dsp.SR;

        // =====================================================================
        //  Instrumente (liefern Mono-Puffer; Platzierung über AddNote)
        // =====================================================================

        static void AddNote(Stereo dst, double[] mono, double start, double gain, double pan)
        {
            Dsp.AddPan(dst, mono, gain, start, pan);
        }

        static double[] EnvApply(double[] d, double attack, double decay, double sustain, double release, double gate)
        {
            for (int i = 0; i < d.Length; i++) d[i] *= Dsp.Adsr((double)i / SR, attack, decay, sustain, release, gate);
            return d;
        }

        /// <summary>Streichinstrument-Ensemble (3 verstimmte Sägezahnstimmen, Vibrato, Tiefpass).</summary>
        static double[] Strings(double dur, double freq, double gain, double bright, double attack, double release, double vibDepth, double vibRate, Random rng)
        {
            int n = (int)(dur * SR);
            var d = new double[n];
            double[] det = { -0.004, 0.003, 0.007 };
            double[] ph = { rng.NextDouble(), rng.NextDouble(), rng.NextDouble() };
            double vph = rng.NextDouble() * 2.0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double vib = 1.0 + vibDepth * Math.Sin(Dsp.TWO_PI * vibRate * t + vph * Dsp.TWO_PI) * Math.Min(1.0, t / 0.35);
                double v = 0.0;
                for (int k = 0; k < 3; k++)
                {
                    double f = freq * (1.0 + det[k]) * vib;
                    v += Dsp.BandSaw(f * t + ph[k], f, 14);
                }
                double env = Dsp.Adsr(t, attack, 0.6, 0.85, release, Math.Max(0.02, dur - release));
                d[i] = v * env * gain * 0.45;
            }
            Dsp.Filter(d, Dsp.LowPass(bright, 0.7));
            Dsp.Filter(d, Dsp.HighPass(freq * 0.55, 0.7));
            return d;
        }

        /// <summary>Kurzes, gestrichenes Staccato (Ostinato/Tremolo-Ersatz).</summary>
        static double[] Spiccato(double dur, double freq, double gain, double bright, Random rng)
        {
            int n = (int)(dur * SR);
            var d = new double[n];
            double p1 = rng.NextDouble(), p2 = rng.NextDouble();
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double env = Math.Min(1.0, t / 0.006) * Math.Exp(-t / (0.055 + dur * 0.28));
                double v = Dsp.BandSaw(freq * t + p1, freq, 18) + 0.55 * Dsp.BandSaw(freq * 1.005 * t + p2, freq, 14);
                d[i] = v * env * gain * 0.5;
            }
            // kurzes Bogenrauschen
            var bow = Dsp.White(n, rng);
            Dsp.Filter(bow, Dsp.BandPass(Math.Min(4000, freq * 4.0), 1.0));
            for (int i = 0; i < n; i++) bow[i] *= Math.Exp(-((double)i / SR) / 0.018) * gain * 0.28;
            for (int i = 0; i < n; i++) d[i] += bow[i];
            Dsp.Filter(d, Dsp.LowPass(bright, 0.7));
            return d;
        }

        /// <summary>Blechbläser: Sägezahn-Ensemble mit Filteröffnung und Vibrato.</summary>
        static double[] Brass(double dur, double freq, double gain, double bright, double attack, double release, Random rng, double swell)
        {
            int n = (int)(dur * SR);
            var raw = new double[n];
            double[] det = { -0.003, 0.004, 0.009 };
            double[] ph = { rng.NextDouble(), rng.NextDouble(), rng.NextDouble() };
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double vib = 1.0 + 0.005 * Math.Sin(Dsp.TWO_PI * 4.8 * t + ph[0] * 6.0) * Math.Min(1.0, t / 0.4);
                double v = 0.0;
                for (int k = 0; k < 3; k++)
                {
                    double f = freq * (1.0 + det[k]) * vib;
                    v += Dsp.BandSaw(f * t + ph[k], f, 16);
                }
                raw[i] = v * 0.4;
            }
            Dsp.SweepLowPass(raw, Math.Min(bright * 0.35, 500), bright, 0.9, 0.55);
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double env = Dsp.Adsr(t, attack, 0.5, 0.8, release, Math.Max(0.02, dur - release));
                double sw = 1.0;
                if (swell > 0.0)
                {
                    double k = Dsp.Clamp(t / Math.Max(0.05, dur - release), 0, 1);
                    sw = 1.0 - swell + swell * k;
                }
                raw[i] *= env * sw * gain;
            }
            return raw;
        }

        /// <summary>Chor-/Vokalfläche: Sägezahn durch drei Formantfilter + Atemrauschen.</summary>
        static double[] Choir(double dur, double freq, double gain, double attack, double release, Random rng, double vowel)
        {
            int n = (int)(dur * SR);
            var src = new double[n];
            double[] det = { -0.006, 0.0, 0.007 };
            double[] ph = { rng.NextDouble(), rng.NextDouble(), rng.NextDouble() };
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double v = 0.0;
                double vib = 1.0 + 0.004 * Math.Sin(Dsp.TWO_PI * 4.5 * t + ph[1] * 6.0);
                for (int k = 0; k < 3; k++)
                {
                    double f = freq * (1.0 + det[k]) * vib;
                    v += Dsp.BandSaw(f * t + ph[k], f, 12);
                }
                src[i] = v * 0.33;
            }
            double[] forms = vowel > 0.5 ? new double[] { 560.0, 1050.0, 2500.0 } : new double[] { 720.0, 1180.0, 2750.0 };
            double[] fg = { 1.0, 0.55, 0.32 };
            var d = new double[n];
            for (int k = 0; k < 3; k++)
            {
                var tmp = new double[n];
                Array.Copy(src, tmp, n);
                Dsp.Filter(tmp, Dsp.BandPass(forms[k], 3.2));
                for (int i = 0; i < n; i++) d[i] += tmp[i] * fg[k];
            }
            var breath = Dsp.White(n, rng);
            Dsp.Filter(breath, Dsp.BandPass(forms[1] * 1.3, 1.2));
            for (int i = 0; i < n; i++)
            {
                double env = Dsp.Adsr((double)i / SR, attack, 0.8, 0.88, release, Math.Max(0.02, dur - release));
                d[i] = (d[i] * 2.0 + breath[i] * 0.12) * env * gain;
            }
            return d;
        }

        /// <summary>Atmosphärischer Synth-Pad (breite, verstimmte Sägezähne, langsamer Filter, weiche Hüllkurve).</summary>
        static double[] Pad(double dur, double freq, double gain, double cutoff, double attack, double release, Random rng)
        {
            int n = (int)(dur * SR);
            var raw = new double[n];
            double[] det = { -0.007, 0.004, 0.011 };
            double[] ph = { rng.NextDouble(), rng.NextDouble(), rng.NextDouble() };
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double v = 0.0;
                for (int k = 0; k < 3; k++)
                {
                    double f = freq * (1.0 + det[k]);
                    v += Dsp.BandSaw(f * t + ph[k], f, 10);
                }
                raw[i] = v * 0.36 + Math.Sin(Dsp.TWO_PI * freq * t) * 0.22;
            }
            Dsp.Filter(raw, Dsp.LowPass(cutoff, 0.7));
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double env = Dsp.Adsr(t, attack, 1.2, 0.86, release, Math.Max(0.02, dur - release));
                double drift = 0.86 + 0.14 * Math.Sin(Dsp.TWO_PI * 0.11 * t + ph[0] * 6.0);
                raw[i] *= env * drift * gain;
            }
            return raw;
        }

        static double[] SubTone(double dur, double freq, double gain, double attack, double release)
        {
            int n = (int)(dur * SR);
            var d = new double[n];
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double env = Dsp.Adsr(t, attack, 0.6, 0.9, release, Math.Max(0.02, dur - release));
                d[i] = (Math.Sin(Dsp.TWO_PI * freq * t) * 0.8 + Math.Sin(Dsp.TWO_PI * freq * 2.0 * t) * 0.12 + Dsp.Tri(freq * t) * 0.15) * env * gain;
            }
            return d;
        }

        static double[] Pluck(double dur, double freq, double gain, double bright, Random rng)
        {
            int n = (int)(dur * SR);
            var raw = new double[n];
            double p1 = rng.NextDouble();
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                raw[i] = (Dsp.BandSaw(freq * t + p1, freq, 12) + 0.4 * Math.Sin(Dsp.TWO_PI * freq * 2.0 * t)) * Math.Exp(-t / (dur * 0.30));
            }
            Dsp.SweepLowPass(raw, bright, 420, 0.8, 0.55);
            for (int i = 0; i < n; i++) raw[i] *= Math.Min(1.0, (double)i / SR / 0.004) * gain;
            return raw;
        }

        static double[] Bell(double dur, double freq, double gain, Random rng)
        {
            int n = (int)(dur * SR);
            var d = new double[n];
            double[] ratios = { 1.0, 2.0, 3.01, 4.21, 5.43 };
            double[] amps = { 1.0, 0.36, 0.18, 0.09, 0.05 };
            double[] dec = { 0.42, 0.24, 0.15, 0.10, 0.07 };
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double v = 0.0;
                for (int k = 0; k < ratios.Length; k++)
                {
                    double f = freq * ratios[k];
                    if (f > SR * 0.42) continue;
                    v += Math.Sin(Dsp.TWO_PI * f * t) * amps[k] * Math.Exp(-t / (dec[k] * dur * 2.2));
                }
                d[i] = v * Math.Min(1.0, t / 0.003) * gain;
            }
            return d;
        }

        static double[] Flute(double dur, double freq, double gain, double attack, double release, Random rng)
        {
            int n = (int)(dur * SR);
            var d = new double[n];
            double vph = rng.NextDouble() * 6.0;
            double p = rng.NextDouble();
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double vib = 1.0 + 0.006 * Math.Sin(Dsp.TWO_PI * 5.1 * t + vph) * Math.Min(1.0, t / 0.5);
                double f = freq * vib;
                double env = Dsp.Adsr(t, attack, 0.5, 0.86, release, Math.Max(0.02, dur - release));
                double ph = f * t + p;
                d[i] = (Math.Sin(Dsp.TWO_PI * ph) * 0.8 + Math.Sin(Dsp.TWO_PI * ph * 2.0) * 0.14 + Dsp.Tri(ph) * 0.12) * env * gain;
            }
            var air = Dsp.White(n, rng);
            Dsp.Filter(air, Dsp.BandPass(Math.Min(9000, freq * 1.5), 2.5));
            for (int i = 0; i < n; i++) d[i] += air[i] * Dsp.Adsr((double)i / SR, attack, 0.5, 0.86, release, Math.Max(0.02, dur - release)) * gain * 0.22;
            return d;
        }

        // --------------------------------------------------------------------- Perkussion

        static double[] Kick(double gain, double f0, double f1, double tau)
        {
            var d = ToneSweep(Math.Max(0.3, tau * 6.0), f0, f1, 0.5, 0.002, tau, 0, 0);
            var click = NoiseBurstS(0.02, 0.004, 0.0006, false, new Random(7));
            Dsp.Add(d, click, 0.35, 0.0);
            for (int i = 0; i < d.Length; i++) d[i] *= gain;
            return d;
        }

        static double[] ToneSweep(double dur, double f0, double f1, double curve, double attack, double tau, double phase, int shape)
        {
            int n = (int)(dur * SR);
            var d = new double[n];
            double ph = phase;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double k = Math.Pow(Dsp.Clamp(t / dur, 0, 1), curve);
                double f = f0 * Math.Pow(f1 / f0, k);
                ph += f / SR;
                double env = (attack > 0 ? Math.Min(1.0, t / attack) : 1.0) * (tau > 0 ? Math.Exp(-t / tau) : 1.0);
                double s = shape == 0 ? Math.Sin(Dsp.TWO_PI * ph) : (shape == 1 ? Dsp.Saw(ph) : Dsp.Tri(ph));
                d[i] = s * env;
            }
            return d;
        }

        static double[] NoiseBurstS(double dur, double tau, double attack, bool pink, Random rng)
        {
            int n = (int)(dur * SR);
            var d = pink ? Dsp.Pink(n, rng) : Dsp.White(n, rng);
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                d[i] *= (attack > 0 ? Math.Min(1.0, t / attack) : 1.0) * (tau > 0 ? Math.Exp(-t / tau) : 1.0);
            }
            return d;
        }

        static double[] Taiko(double gain, double pitch, Random rng, double tau)
        {
            double dur = Math.Max(0.7, tau * 6.5);
            var body = ToneSweep(dur, 150.0 * pitch, 52.0 * pitch, 0.42, 0.003, tau, 0, 0);
            Dsp.Saturate(body, 1.5);
            var skin = NoiseBurstS(0.3, 0.06, 0.002, true, rng);
            Dsp.Filter(skin, Dsp.BandPass(420.0 * pitch, 0.8));
            var crack = NoiseBurstS(0.06, 0.012, 0.0008, false, rng);
            Dsp.Filter(crack, Dsp.BandPass(1700.0 * pitch, 0.9));
            var d = new double[body.Length];
            Dsp.Add(d, skin, 0.55, 0.0);
            Dsp.Add(d, crack, 0.3, 0.0);
            for (int i = 0; i < body.Length; i++) d[i] += body[i];
            for (int i = 0; i < d.Length; i++) d[i] *= gain;
            Dsp.Filter(d, Dsp.LowPass(3600, 0.7));
            return d;
        }

        static double[] Snare(double gain, Random rng)
        {
            double dur = 0.24;
            var n1 = NoiseBurstS(dur, 0.055, 0.001, false, rng);
            Dsp.Filter(n1, Dsp.BandPass(1900, 0.8));
            var n2 = NoiseBurstS(dur, 0.035, 0.001, false, rng);
            Dsp.Filter(n2, Dsp.HighPass(4500, 0.7));
            var body = ToneSweep(0.16, 210, 150, 0.5, 0.001, 0.045, 0, 2);
            var d = new double[(int)(dur * SR)];
            Dsp.Add(d, n1, 0.8, 0.0);
            Dsp.Add(d, n2, 0.35, 0.0);
            Dsp.Add(d, body, 0.5, 0.0);
            for (int i = 0; i < d.Length; i++) d[i] *= gain;
            return d;
        }

        static double[] Hat(double gain, double dur, Random rng)
        {
            var d = NoiseBurstS(dur, dur * 0.28, 0.001, false, rng);
            Dsp.Filter(d, Dsp.HighPass(6800, 0.8));
            for (int i = 0; i < d.Length; i++) d[i] *= gain;
            return d;
        }

        static double[] Cymbal(double gain, double dur, double swell, Random rng)
        {
            double d0 = dur;
            var d = NoiseBurstS(d0, swell > 0.5 ? d0 * 0.35 : d0 * 0.28, swell > 0.5 ? d0 * 0.75 : 0.004, false, rng);
            Dsp.Filter(d, Dsp.HighPass(3600, 0.7));
            Dsp.Filter(d, Dsp.Peak(7200, 0.8, 4.0));
            for (int i = 0; i < d.Length; i++) d[i] *= gain;
            return d;
        }

        static double[] Riser(double dur, double gain, Random rng)
        {
            var d = NoiseBurstS(dur, 0.0, 0.0, true, rng);
            Dsp.SweepBandPass(d, 250, 3800, 1.4, 2.0);
            int n = d.Length;
            for (int i = 0; i < n; i++)
            {
                double k = (double)i / n;
                d[i] *= k * k * gain;
            }
            // aufsteigender Ton
            double ph = 0;
            for (int i = 0; i < n; i++)
            {
                double k = (double)i / n;
                double f = 180.0 * Math.Pow(4.0, k);
                ph += f / SR;
                d[i] += Dsp.Saw(ph) * 0.25 * k * k * gain;
            }
            Dsp.Filter(d, Dsp.LowPass(3600, 0.7));
            return d;
        }

        static double[] Impact(double gain, double pitch)
        {
            double dur = 1.8;
            var body = ToneSweep(dur, 78.0 * pitch, 27.0 * pitch, 0.42, 0.004, 0.42, 0, 0);
            Dsp.Saturate(body, 1.4);
            var thud = NoiseBurstS(0.7, 0.14, 0.003, true, new Random(9));
            Dsp.Filter(thud, Dsp.LowPass(900, 0.7));
            var d = new double[(int)(dur * SR)];
            Dsp.Add(d, thud, 0.5, 0.0);
            for (int i = 0; i < d.Length; i++) d[i] += body[i] * 0.95;
            for (int i = 0; i < d.Length; i++) d[i] *= gain;
            return d;
        }

        static double[] Timpani(double gain, double freq, Random rng, double tau)
        {
            double dur = tau * 6.0;
            var body = ToneSweep(dur, freq * 1.08, freq, 0.5, 0.003, tau, 0, 0);
            var skin = NoiseBurstS(0.25, 0.05, 0.002, true, rng);
            Dsp.Filter(skin, Dsp.BandPass(freq * 2.4, 0.8));
            var d = new double[(int)(dur * SR)];
            Dsp.Add(d, skin, 0.4, 0.0);
            for (int i = 0; i < d.Length && i < body.Length; i++) d[i] += body[i] * 0.9;
            for (int i = 0; i < d.Length; i++) d[i] *= gain;
            return d;
        }

        // =====================================================================
        //  Mischung & Endbearbeitung
        // =====================================================================

        static Stereo FinishTrack(Stereo dry, double loopSeconds, bool loop, double room, double damp, double wetMix, double targetRms, double peak)
        {
            int total = dry.N;
            var wet = Dsp.ReverbStereo(dry, room, damp, wetMix, 1.0);
            Stereo mix;
            if (loop)
            {
                int loopN = (int)(loopSeconds * SR);
                mix = new Stereo(loopN);
                for (int i = 0; i < loopN; i++)
                {
                    double l = wet.L[i], r = wet.R[i];
                    if (loopN + i < total) { l += wet.L[loopN + i]; r += wet.R[loopN + i]; }
                    mix.L[i] = l; mix.R[i] = r;
                }
            }
            else
            {
                mix = wet;
            }
            // Sanfte Buskompression + weiche Sättigung + Einpegelung
            Dsp.CompressStereo(mix, -14.0, 2.2, 18.0, 260.0, 0.0);
            double rms = Dsp.RmsStereo(mix);
            if (rms > 1e-6)
            {
                double g = targetRms / rms;
                for (int i = 0; i < mix.N; i++) { mix.L[i] *= g; mix.R[i] *= g; }
            }
            Dsp.SaturateStereo(mix, 1.15);
            Dsp.LimitStereo(mix, peak);
            // Endpunkte bei Nicht-Loops sauber ausblenden
            if (!loop) Dsp.FadeEdgesStereo(mix, 0.01, 0.35);
            return mix;
        }

        // =====================================================================
        //  1) Hauptmenü-Thema – 80 BPM, D-Moll, 16 Takte (48 s), Loop
        // =====================================================================

        public static Stereo MenuTheme()
        {
            const double BPM = 80.0;
            double beat = 60.0 / BPM, bar = beat * 4.0, loopSec = 48.0;
            int loopN = (int)(loopSec * SR), tailN = (int)(4.0 * SR);
            var s = new Stereo(loopN + tailN);
            var rng = new Random(1001);

            // Harmonik je 4 Takte: Dm – Bb – Gm – A
            int[][] chords = new int[][] {
                new int[] { 50, 57, 62, 65, 69 },      // D3 A3 D4 F4 A4
                new int[] { 46, 53, 58, 62, 65 },      // Bb2 F3 Bb3 D4 F4
                new int[] { 43, 50, 55, 58, 62 },      // G2 D3 G3 Bb3 D4
                new int[] { 45, 52, 57, 61, 64 },      // A2 E3 A3 C#4 E4
            };
            int[] roots = { 38, 34, 31, 33 }; // D2 Bb1 G1 A1
            double[] sectionPan = { -0.25, 0.2, -0.1, 0.25 };

            for (int sec = 0; sec < 4; sec++)
            {
                double start = sec * 4 * bar;
                // Pad (breite Fläche)
                for (int k = 0; k < chords[sec].Length; k++)
                {
                    double f = Dsp.Midi(chords[sec][k]);
                    double pan = -0.5 + k * 0.25;
                    var pad = Pad(4 * bar + 1.5, f, 0.15, 1300, 1.4, 2.2, rng);
                    AddNote(s, pad, start, 1.0, pan);
                }
                // Sub-Bass ganztönig
                var sub = SubTone(4 * bar, Dsp.Midi(roots[sec]), 0.34, 0.25, 0.9);
                AddNote(s, sub, start, 1.0, 0.0);
                // Chor (ab zweiter Sektion)
                if (sec >= 1)
                {
                    for (int k = 1; k < 4; k++)
                    {
                        double f = Dsp.Midi(chords[sec][k] + 12);
                        var ch = Choir(4 * bar + 0.8, f, 0.13, 1.2, 1.8, rng, sec % 2);
                        AddNote(s, ch, start, 1.0, -0.35 + 0.3 * k);
                    }
                }
                // Tiefes Blech als Fundament (Schwellklang am Sektionsanfang)
                var br = Brass(bar * 1.9, Dsp.Midi(roots[sec] + 12), 0.22, 1100, 0.22, 0.9, rng, 0.5);
                AddNote(s, br, start, 1.0, -0.2);
                var br2 = Brass(bar * 1.9, Dsp.Midi(chords[sec][2]), 0.16, 1500, 0.25, 0.9, rng, 0.5);
                AddNote(s, br2, start + 0.04, 1.0, 0.3);
            }

            // Streichermelodie (Takte 1–16): MIDI, Länge in Beats
            double[][] melody = new double[][] {
                // Takt 1–4 (Dm)
                new double[] { 69, 2 }, new double[] { 65, 1 }, new double[] { 67, 1 },
                new double[] { 69, 3 }, new double[] { 74, 1 },
                new double[] { 72, 1 }, new double[] { 70, 1 }, new double[] { 69, 2 },
                new double[] { 65, 2 }, new double[] { 64, 1 }, new double[] { 62, 1 },
                // Takt 5–8 (Bb)
                new double[] { 62, 1 }, new double[] { 65, 1 }, new double[] { 70, 2 },
                new double[] { 69, 1 }, new double[] { 67, 1 }, new double[] { 65, 2 },
                new double[] { 67, 1 }, new double[] { 69, 1 }, new double[] { 70, 1.5 }, new double[] { 72, 0.5 },
                new double[] { 74, 3 },
                // Takt 9–12 (Gm)
                new double[] { 67, 2 }, new double[] { 70, 1 }, new double[] { 74, 1 },
                new double[] { 72, 1 }, new double[] { 70, 1 }, new double[] { 69, 2 },
                new double[] { 67, 1 }, new double[] { 69, 1 }, new double[] { 70, 2 },
                new double[] { 69, 3 },
                // Takt 13–16 (A)
                new double[] { 69, 2 }, new double[] { 73, 1 }, new double[] { 76, 1 },
                new double[] { 74, 1 }, new double[] { 73, 1 }, new double[] { 71, 1 }, new double[] { 69, 1 },
                new double[] { 69, 2 }, new double[] { 67, 1 }, new double[] { 64, 1 },
                new double[] { 64, 2 }, new double[] { 61, 1 }, new double[] { 64, 1 },
            };
            double t = 0.0;
            int mIdx = 0;
            foreach (double[] note in melody)
            {
                double dur = note[1] * beat;
                double f = Dsp.Midi(note[0]);
                double accent = (mIdx % 5 == 0) ? 1.0 : 0.86;
                var lead = Strings(dur + 0.3, f, 0.50 * accent, 4200, 0.11, 0.32, 0.0045, 5.1, rng);
                AddNote(s, lead, t, 1.0, 0.12);
                // Oktav-Verdopplung in Bratschen/Celli (nur Sektionen B–D)
                if (t >= 4 * bar - 0.01)
                {
                    var low = Strings(dur + 0.25, f * 0.5, 0.24 * accent, 2400, 0.14, 0.3, 0.004, 5.0, rng);
                    AddNote(s, low, t, 1.0, -0.22);
                }
                t += dur;
                mIdx++;
            }

            // Gläserne Klavier-/Synth-Arpeggien (Achtelnoten) ab Sektion B
            double[][] arpPat = new double[][] {
                new double[] { 0, 2, 3, 4, 3, 2, 3, 1 },
                new double[] { 0, 2, 4, 3, 4, 2, 3, 1 },
                new double[] { 0, 1, 3, 4, 3, 1, 2, 1 },
                new double[] { 0, 2, 3, 4, 2, 3, 1, 2 },
            };
            for (int b = 4; b < 16; b++)
            {
                int sec = b / 4;
                for (int e = 0; e < 8; e++)
                {
                    double at = b * bar + e * beat * 0.5;
                    int degree = (int)arpPat[sec][e];
                    double f = Dsp.Midi(chords[sec][degree] + 12);
                    var pl = Pluck(0.9, f, 0.14, 2600, rng);
                    AddNote(s, pl, at, 1.0, ((e % 2 == 0) ? -0.35 : 0.35));
                }
            }
            // Glocken-Akzente an Sektionsanfängen und Takt 8/16
            double[] bellTimes = { 0.0, 12.0, 24.0, 36.0, 22.5, 46.5 };
            double[] bellNotes = { 74, 74, 74, 73, 81, 76 };
            for (int i = 0; i < bellTimes.Length; i++)
                AddNote(s, Bell(3.5, Dsp.Midi(bellNotes[i]), 0.22, rng), bellTimes[i], 1.0, 0.3);

            // Perkussion: weiche Herzschläge, Paukenschläge, Becken, Paukenwirbel
            for (int b = 4; b < 16; b++)
            {
                if (b % 4 == 0 && b != 12) continue;
                AddNote(s, Kick(0.22, 92, 42, 0.16), b * bar, 1.0, 0.0);
                AddNote(s, Kick(0.15, 88, 42, 0.14), b * bar + 2 * beat, 1.0, 0.0);
            }
            double[] impactBars = { 0, 4, 8, 12 };
            foreach (int b in impactBars)
                AddNote(s, Taiko(0.34, 0.85, rng, 0.32), b * bar, 1.0, 0.0);
            AddNote(s, Cymbal(0.20, 3.0, 0.3, rng), 0.0, 1.0, -0.25);
            AddNote(s, Cymbal(0.22, 3.0, 0.3, rng), 24.0, 1.0, 0.25);
            AddNote(s, Cymbal(0.16, 2.6, 1.0, rng), 33.0, 1.0, 0.0); // Beckenschwellen in Sektion D
            AddNote(s, Cymbal(0.16, 2.6, 1.0, rng), 45.0, 1.0, 0.0);
            // Paukenwirbel auf dem letzten Takt (Führung zu Takt 1)
            for (int k = 0; k < 14; k++)
            {
                double kt = 45.6 + k * 0.165;
                AddNote(s, Timpani(0.10 + 0.014 * k, Dsp.Midi(45), rng, 0.12), kt, 1.0, 0.15);
            }
            // Riser vor Sektion C und vor dem Loop-Neubeginn
            AddNote(s, Riser(1.8, 0.20, rng), 22.2, 1.0, 0.0);
            AddNote(s, Riser(1.8, 0.22, rng), 46.2, 1.0, 0.0);

            // Hall + Ping-Pong-Delay auf Arp-Ebene (leicht)
            var rev = Dsp.ReverbStereo(s, 0.72, 0.32, 0.0, 1.0);
            return FinishTrack(rev, loopSec, true, 0.68, 0.30, 0.55, 0.155, 0.94);
        }

        // =====================================================================
        //  2) Kampagnen-Thema – 80 BPM, 12 Takte (36 s), Loop
        // =====================================================================

        public static Stereo CampaignTheme()
        {
            const double BPM = 80.0;
            double beat = 60.0 / BPM, bar = beat * 4.0, loopSec = 36.0;
            int loopN = (int)(loopSec * SR), tailN = (int)(4.0 * SR);
            var s = new Stereo(loopN + tailN);
            var rng = new Random(2002);

            int[][] chords = new int[][] {
                new int[] { 53, 57, 60, 64, 69 },   // Fmaj7: F3 A3 C4 E4 A4
                new int[] { 57, 60, 64, 67, 72 },   // Am7: A3 C4 E4 G4 C5
                new int[] { 50, 53, 57, 60, 64 },   // Dm9: D3 F3 A3 C4 E4
                new int[] { 55, 59, 62, 64, 67 },   // G6: G3 B3 D4 E4 G4
            };
            int[] roots = { 41, 45, 38, 43 };
            double[] pans = { -0.2, 0.25, -0.15, 0.2 };
            for (int sec = 0; sec < 4; sec++)
            {
                double start = sec * 3 * bar;
                for (int k = 0; k < chords[sec].Length; k++)
                {
                    var pad = Pad(3 * bar + 1.4, Dsp.Midi(chords[sec][k]), 0.135, 1500, 1.0, 1.8, rng);
                    AddNote(s, pad, start, 1.0, -0.55 + 0.27 * k);
                }
                AddNote(s, SubTone(3 * bar, Dsp.Midi(roots[sec]), 0.30, 0.3, 0.9), start, 1.0, 0.0);
                // weicher Chor
                for (int k = 1; k < 4; k += 2)
                    AddNote(s, Choir(3 * bar + 0.7, Dsp.Midi(chords[sec][k] + 12), 0.11, 1.0, 1.5, rng, (sec + k) % 2), start, 1.0, -0.3 + 0.3 * k);
                // luftiges Flächenrauschen
                AddNote(s, Cymbal(0.10, 3 * bar, 1.0, rng), start, 1.0, pans[sec]);
            }

            // Schimmerndes Arpeggio (Achtelnoten, aufsteigend/absteigend)
            int[] arpOrder = { 0, 1, 2, 3, 4, 3, 2, 1 };
            for (int b = 0; b < 12; b++)
            {
                int sec = b / 3;
                for (int e = 0; e < 8; e++)
                {
                    double at = b * bar + e * beat * 0.5;
                    int degree = arpOrder[(e + b) % 8];
                    double f = Dsp.Midi(chords[sec][degree] + 12);
                    var pl = Pluck(1.1, f, 0.115, 3000, rng);
                    AddNote(s, pl, at, 1.0, (e % 2 == 0) ? -0.4 : 0.4);
                    if (e % 4 == 0)
                        AddNote(s, Bell(2.2, f * 2.0, 0.10, rng), at, 1.0, (e % 8 == 0) ? 0.45 : -0.45);
                }
            }

            // Flöten-/Synth-Leitmotiv: MIDI, Länge in Beats (12 Takte)
            double[][] lead = new double[][] {
                new double[] { 72, 2 }, new double[] { 76, 1 }, new double[] { 77, 1 },
                new double[] { 81, 2 }, new double[] { 79, 2 },
                new double[] { 76, 3 }, new double[] { 72, 1 },
                new double[] { 76, 2 }, new double[] { 79, 1 }, new double[] { 81, 1 },
                new double[] { 84, 2 }, new double[] { 79, 2 },
                new double[] { 74, 3 }, new double[] { 76, 1 },
                new double[] { 77, 2 }, new double[] { 76, 1 }, new double[] { 74, 1 },
                new double[] { 81, 2 }, new double[] { 84, 2 },
                new double[] { 81, 3 }, new double[] { 79, 1 },
                new double[] { 79, 2 }, new double[] { 76, 1 }, new double[] { 74, 1 },
                new double[] { 79, 2 }, new double[] { 71, 2 },
                new double[] { 74, 3 }, new double[] { 76, 1 },
            };
            double t = 0.0;
            foreach (double[] note in lead)
            {
                double dur = note[1] * beat;
                AddNote(s, Flute(dur + 0.2, Dsp.Midi(note[0]), 0.44, 0.09, 0.3, rng), t, 1.0, 0.15);
                AddNote(s, Strings(dur + 0.25, Dsp.Midi(note[0] - 12), 0.14, 2600, 0.15, 0.3, 0.003, 4.8, rng), t, 1.0, -0.25);
                t += dur;
            }

            // Leichte Perkussion
            for (int b = 0; b < 12; b++)
            {
                double at = b * bar;
                if (b >= 3)
                {
                    AddNote(s, Kick(0.20, 86, 40, 0.16), at, 1.0, 0.0);
                    AddNote(s, Kick(0.12, 86, 40, 0.14), at + 2 * beat, 1.0, 0.0);
                }
                if (b >= 6)
                {
                    for (int e = 0; e < 8; e++)
                        AddNote(s, Hat(e % 2 == 0 ? 0.05 : 0.03, 0.035, rng), at + e * beat * 0.5, 1.0, e % 2 == 0 ? 0.3 : -0.3);
                }
            }
            AddNote(s, Taiko(0.24, 0.9, rng, 0.3), 0.0, 1.0, 0.0);
            AddNote(s, Taiko(0.24, 0.9, rng, 0.3), 9.0, 1.0, 0.0);
            AddNote(s, Taiko(0.26, 0.9, rng, 0.3), 18.0, 1.0, 0.0);
            AddNote(s, Taiko(0.26, 0.9, rng, 0.3), 27.0, 1.0, 0.0);
            AddNote(s, Riser(1.6, 0.16, rng), 7.6, 1.0, 0.0);
            AddNote(s, Riser(1.6, 0.16, rng), 16.6, 1.0, 0.0);
            AddNote(s, Riser(1.8, 0.18, rng), 34.2, 1.0, 0.0);

            var withRev = Dsp.ReverbStereo(s, 0.74, 0.28, 0.0, 1.0);
            return FinishTrack(withRev, loopSec, true, 0.70, 0.28, 0.6, 0.15, 0.93);
        }

        // =====================================================================
        //  3) Ruhige Gameplay-Musik – 96 BPM, D-Moll, 16 Takte (40 s), Loop
        // =====================================================================

        public static Stereo GameplayCalm()
        {
            const double BPM = 96.0;
            double beat = 60.0 / BPM, bar = beat * 4.0, loopSec = 40.0;
            int loopN = (int)(loopSec * SR), tailN = (int)(4.0 * SR);
            var s = new Stereo(loopN + tailN);
            var rng = new Random(3003);

            int[][] chords = new int[][] {
                new int[] { 50, 57, 64, 65, 69 },   // Dm(add9): D3 A3 E4 F4 A4
                new int[] { 46, 53, 57, 62, 69 },   // Bbmaj7: Bb2 F3 A3 D4 A4
                new int[] { 43, 50, 58, 62, 67 },   // Gm: G2 D3 Bb3 D4 G4
                new int[] { 45, 52, 57, 62, 64 },   // A(sus4): A2 E3 A3 D4 E4
            };
            int[] roots = { 38, 34, 43, 33 };
            int[] arpSteps = { 0, 1, 2, 3, 4, 3, 2, 1 };

            for (int sec = 0; sec < 4; sec++)
            {
                double start = sec * 4 * bar;
                // Tiefe Pad-Fläche
                for (int k = 0; k < chords[sec].Length; k++)
                {
                    var pad = Pad(4 * bar + 1.6, Dsp.Midi(chords[sec][k]), 0.135, 1100, 1.6, 2.4, rng);
                    AddNote(s, pad, start, 1.0, -0.5 + 0.25 * k);
                }
                AddNote(s, SubTone(4 * bar + 0.8, Dsp.Midi(roots[sec]), 0.30, 0.5, 1.4), start, 1.0, 0.0);
                // Pulsierender Bass (Achtel)
                for (int e = 0; e < 32; e++)
                {
                    double at = start + e * beat * 0.5;
                    double f = Dsp.Midi(roots[sec] + 12);
                    var pulse = SubTone(beat * 0.48, f, 0.20, 0.008, 0.12);
                    AddNote(s, pulse, at, 1.0, 0.0);
                }
                // Arpeggio
                for (int e = 0; e < 32; e++)
                {
                    double at = start + e * beat * 0.5;
                    int degree = arpSteps[e % 8];
                    double f = Dsp.Midi(chords[sec][degree] + 12);
                    var pl = Pluck(1.3, f, 0.115, 2200, rng);
                    AddNote(s, pl, at, 1.0, (e % 4 < 2) ? -0.38 : 0.38);
                }
                // Ruhige hohe Streichertöne (eine lange Linie je Sektion)
                double[] line = { 69, 65, 67, 64 };
                double[] line2 = { 74, 74, 74, 69 };
                AddNote(s, Strings(4 * bar, Dsp.Midi((int)line[sec]), 0.20, 3200, 0.9, 1.4, 0.006, 4.6, rng), start, 1.0, 0.2);
                AddNote(s, Strings(2 * bar, Dsp.Midi((int)line2[sec]), 0.14, 3600, 0.8, 1.2, 0.006, 4.9, rng), start + 2 * bar, 1.0, -0.25);
                // Weicher Chor
                AddNote(s, Choir(4 * bar + 0.5, Dsp.Midi(chords[sec][2] + 12), 0.10, 1.4, 1.6, rng, sec % 2), start, 1.0, -0.15);
            }
            // Sektion D: Dominante verstärkt (C# statt D in der oberen Fläche)
            AddNote(s, Strings(2 * bar, Dsp.Midi(73), 0.10, 3000, 0.8, 1.2, 0.005, 4.5, rng), 14 * bar, 1.0, 0.3);

            // Dezente Perkussion: Herzschlag + spärliche Glocken
            for (int b = 4; b < 16; b++)
            {
                double at = b * bar;
                AddNote(s, Kick(0.20, 86, 40, 0.18), at, 1.0, 0.0);
                AddNote(s, Kick(0.13, 82, 40, 0.15), at + 2 * beat, 1.0, 0.0);
            }
            double[] bellT = { 0.0, 2.5, 10.0, 12.5, 20.0, 22.5, 30.0, 32.5 };
            double[] bellN = { 74, 69, 74, 77, 74, 70, 74, 76 };
            for (int i = 0; i < bellT.Length; i++)
                AddNote(s, Bell(3.0, Dsp.Midi((int)bellN[i]), 0.15, rng), bellT[i], 1.0, (i % 2 == 0) ? 0.38 : -0.38);
            AddNote(s, Cymbal(0.14, 3.2, 1.0, rng), 19.2, 1.0, 0.0);
            AddNote(s, Cymbal(0.14, 3.2, 1.0, rng), 38.4, 1.0, 0.0);
            AddNote(s, Taiko(0.20, 0.85, rng, 0.3), 0.0, 1.0, 0.0);
            AddNote(s, Taiko(0.20, 0.85, rng, 0.3), 20.0, 1.0, 0.0);
            AddNote(s, Riser(1.4, 0.12, rng), 18.8, 1.0, 0.0);
            AddNote(s, Riser(1.8, 0.14, rng), 38.2, 1.0, 0.0);

            var withRev = Dsp.ReverbStereo(s, 0.74, 0.30, 0.0, 1.0);
            return FinishTrack(withRev, loopSec, true, 0.70, 0.30, 0.55, 0.145, 0.92);
        }

        // =====================================================================
        //  4) Intensive Kampfmusik – 96 BPM, D-Moll, 16 Takte (40 s), Loop
        // =====================================================================

        public static Stereo GameplayCombat()
        {
            const double BPM = 96.0;
            double beat = 60.0 / BPM, bar = beat * 4.0, loopSec = 40.0;
            int loopN = (int)(loopSec * SR), tailN = (int)(4.0 * SR);
            var s = new Stereo(loopN + tailN);
            var rng = new Random(4004);

            // Wurzeln je Takt: Dm Dm Bb C | Dm Dm Bb A | Dm Dm F C | Bb C Dm A
            int[] rootMidi = { 38, 38, 34, 36, 38, 38, 34, 33, 38, 38, 41, 36, 34, 36, 38, 33 };
            int[] ostLow = { 50, 50, 46, 48, 50, 50, 46, 45, 50, 50, 53, 48, 46, 48, 50, 45 };
            int[] ostHi = { 53, 53, 50, 52, 53, 53, 50, 49, 53, 53, 57, 52, 50, 52, 53, 49 };
            int[] chordThird = { 65, 65, 62, 64, 65, 65, 62, 61, 65, 65, 65, 64, 62, 64, 65, 61 };
            int[] chordFifth = { 69, 69, 65, 67, 69, 69, 65, 64, 69, 69, 69, 67, 65, 67, 69, 64 };

            for (int b = 0; b < 16; b++)
            {
                double at = b * bar;
                // 1) Treibendes tiefes Streicher-Ostinato (Achtel, akzentuiert)
                for (int e = 0; e < 8; e++)
                {
                    int note = (e == 6) ? ostHi[b] : ostLow[b];
                    if (e == 7 && b % 2 == 1) note = ostHi[b] - 2;
                    double g = (e == 0) ? 0.34 : (e == 4 ? 0.30 : (e == 6 ? 0.28 : 0.24));
                    AddNote(s, Spiccato(0.24, Dsp.Midi(note), g, 2300, rng), at + e * beat * 0.5, 1.0, (e % 2 == 0) ? -0.18 : 0.18);
                }
                // 2) Pulsierender Synth-Bass (Achtel)
                for (int e = 0; e < 8; e++)
                {
                    double f = Dsp.Midi(rootMidi[b] + 12);
                    double g = (e % 2 == 0) ? 0.36 : 0.28;
                    var bs = SubTone(beat * 0.46, f, g, 0.006, 0.08);
                    AddNote(s, bs, at + e * beat * 0.5, 1.0, 0.0);
                }
                // 3) Blechbläser-Akzente (Takte 0,1,4,8,9,12,14)
                if (b == 0 || b == 1 || b == 4 || b == 8 || b == 9 || b == 12 || b == 14)
                {
                    double[] stabNotes = { ostLow[b] + 12, chordThird[b], chordFifth[b] };
                    for (int k = 0; k < stabNotes.Length; k++)
                    {
                        var br = Brass(0.95, Dsp.Midi(stabNotes[k]), 0.26 - 0.04 * k, 3000, 0.035, 0.5, rng, 0.4);
                        AddNote(s, br, at, 1.0, -0.3 + 0.3 * k);
                    }
                }
                // 4) Hohe Streicher (Tremolo-Fläche, je 4 Takte)
                if (b % 4 == 0)
                {
                    double[] hiNotes = { 74, 69 };
                    AddNote(s, TremoloStrings(4 * bar, Dsp.Midi((int)hiNotes[(b / 4) % 2]), 0.14, rng), at, 1.0, 0.25);
                }
                // 5) Chor-Akzente auf Viertaktern
                if (b % 4 == 0)
                {
                    for (int k = 0; k < 3; k++)
                    {
                        int note = (k == 0) ? ostLow[b] + 12 : (k == 1 ? chordThird[b] + 12 : chordFifth[b] + 12);
                        AddNote(s, Choir(1.1, Dsp.Midi(note), 0.16, 0.05, 0.6, rng, 0), at, 1.0, -0.25 + 0.25 * k);
                    }
                }

                // 6) Perkussion: treibende Taiko/Kick-Pattern, Snare ab Takt 3, Hats ab Takt 4
                AddNote(s, Kick(0.40, 110, 44, 0.15), at, 1.0, 0.0);
                AddNote(s, Kick(0.32, 105, 44, 0.14), at + 2 * beat, 1.0, 0.0);
                AddNote(s, Taiko(0.34, 0.92, rng, 0.24), at, 1.0, -0.15);
                AddNote(s, Taiko(0.26, 1.0, rng, 0.2), at + 1.5 * beat, 1.0, 0.2);
                AddNote(s, Taiko(0.30, 0.88, rng, 0.22), at + 2 * beat, 1.0, 0.12);
                AddNote(s, Taiko(0.20, 1.05, rng, 0.16), at + 3.25 * beat, 1.0, -0.2);
                if (b % 4 == 3)
                {
                    // Wirbel-Fill zum Viertakter
                    for (int f = 0; f < 4; f++)
                        AddNote(s, Taiko(0.14 + 0.05 * f, 1.05 + 0.05 * f, rng, 0.11), at + 3 * beat + f * beat * 0.25, 1.0, (f % 2 == 0) ? -0.3 : 0.3);
                }
                if (b >= 3)
                {
                    AddNote(s, Snare(0.25, rng), at + beat, 1.0, -0.12);
                    AddNote(s, Snare(0.27, rng), at + 3 * beat, 1.0, 0.12);
                }
                if (b >= 4)
                {
                    for (int e = 0; e < 8; e++)
                        AddNote(s, Hat(e % 2 == 0 ? 0.075 : 0.045, 0.04, rng), at + e * beat * 0.5, 1.0, (e % 2 == 0) ? 0.3 : -0.3);
                }
                if (b % 4 == 0) AddNote(s, Cymbal(0.22, 2.2, 0.004, rng), at, 1.0, (b % 8 == 0) ? -0.25 : 0.25);
            }
            // Übergänge: Riser + Impact an Viertaktern
            double[] trans = { 0.0, 10.0, 20.0, 30.0, 38.4 };
            foreach (double tt in trans)
            {
                AddNote(s, Impact(0.42, 0.95), tt, 1.0, 0.0);
            }
            AddNote(s, Riser(1.5, 0.26, rng), 8.5, 1.0, 0.0);
            AddNote(s, Riser(1.5, 0.26, rng), 18.5, 1.0, 0.0);
            AddNote(s, Riser(1.5, 0.28, rng), 28.5, 1.0, 0.0);
            AddNote(s, Riser(1.8, 0.3, rng), 38.2, 1.0, 0.0);
            // Heroisches Motiv in den Takten 9–12 (Streicher + Horn)
            double[][] motif = new double[][] {
                new double[] { 9 * bar + 0 * beat, 1.5, 74 }, new double[] { 9 * bar + 1.5 * beat, 0.5, 76 },
                new double[] { 9 * bar + 2 * beat, 1.0, 77 }, new double[] { 9 * bar + 3 * beat, 1.0, 74 },
                new double[] { 10 * bar + 0 * beat, 2.0, 72 }, new double[] { 10 * bar + 2 * beat, 2.0, 74 },
                new double[] { 11 * bar + 0 * beat, 1.5, 77 }, new double[] { 11 * bar + 1.5 * beat, 0.5, 76 },
                new double[] { 11 * bar + 2 * beat, 2.0, 72 },
            };
            foreach (double[] m in motif)
            {
                AddNote(s, Strings(m[1] * beat, Dsp.Midi((int)m[2]), 0.34, 4200, 0.06, 0.25, 0.004, 5.4, rng), m[0], 1.0, 0.15);
                AddNote(s, Brass(m[1] * beat, Dsp.Midi((int)m[2] - 12), 0.22, 2600, 0.05, 0.25, rng, 0.2), m[0], 1.0, -0.2);
            }

            var withRev = Dsp.ReverbStereo(s, 0.68, 0.32, 0.0, 1.0);
            return FinishTrack(withRev, loopSec, true, 0.66, 0.32, 0.5, 0.19, 0.95);
        }

        static double[] TremoloStrings(double dur, double freq, double gain, Random rng)
        {
            int n = (int)(dur * SR);
            var d = new double[n];
            double p1 = rng.NextDouble(), p2 = rng.NextDouble();
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double trem = 0.62 + 0.38 * Math.Sin(Dsp.TWO_PI * (10.5 + 0.4 * Math.Sin(Dsp.TWO_PI * 0.7 * t)) * t);
                double v = Dsp.BandSaw(freq * t + p1, freq, 14) + 0.5 * Dsp.BandSaw(freq * 1.006 * t + p2, freq, 10);
                double env = Dsp.Adsr(t, 0.25, 0.7, 0.86, 0.7, Math.Max(0.02, dur - 0.7));
                d[i] = v * env * trem * gain * 0.5;
            }
            Dsp.Filter(d, Dsp.LowPass(4200, 0.7));
            Dsp.Filter(d, Dsp.HighPass(freq * 0.6, 0.7));
            return d;
        }

        // =====================================================================
        //  5) Bosskampf-Musik – 120 BPM, D-Moll/Phrygisch, 20 Takte (40 s), Loop
        // =====================================================================

        public static Stereo BossTheme()
        {
            const double BPM = 120.0;
            double beat = 60.0 / BPM, bar = beat * 4.0, loopSec = 40.0;
            int loopN = (int)(loopSec * SR), tailN = (int)(4.0 * SR);
            var s = new Stereo(loopN + tailN);
            var rng = new Random(5005);

            // Takte 0-3 Dm, 4-7 Eb, 8-11 Dm (Motiv), 12-15 C, 16-19 Dm/Dm/Eb/A
            int[] rootMidi = { 38, 38, 38, 38, 39, 39, 39, 39, 38, 38, 38, 38, 36, 36, 36, 36, 38, 38, 39, 33 };
            int[] ostLow = { 50, 50, 50, 50, 51, 51, 51, 51, 50, 50, 50, 50, 48, 48, 48, 48, 50, 50, 51, 45 };
            int[] ostHi = { 51, 50, 51, 50, 50, 51, 50, 51, 51, 50, 53, 50, 51, 48, 50, 48, 51, 50, 49, 49 };
            int[] chordThird = { 65, 65, 65, 65, 66, 66, 66, 66, 65, 65, 65, 65, 64, 64, 64, 64, 65, 65, 66, 61 };
            int[] chordFifth = { 69, 69, 69, 69, 70, 70, 70, 70, 69, 69, 69, 69, 67, 67, 67, 67, 69, 69, 70, 64 };

            for (int b = 0; b < 20; b++)
            {
                double at = b * bar;
                // Tiefes Blech-Ostinato (Achtel) mit phrygischer Färbung
                for (int e = 0; e < 8; e++)
                {
                    int note = (e == 6 || e == 7) ? ostHi[b] : ostLow[b];
                    double g = (e == 0) ? 0.36 : (e == 4 ? 0.32 : 0.27);
                    AddNote(s, BrassSpicc(0.2, Dsp.Midi(note), g, 2100, rng), at + e * beat * 0.5, 1.0, (e % 2 == 0) ? -0.2 : 0.2);
                }
                // Sub-Bass ganztönig + Achtel-Puls
                AddNote(s, SubTone(bar, Dsp.Midi(rootMidi[b]), 0.40, 0.02, 0.3), at, 1.0, 0.0);
                for (int e = 0; e < 8; e++)
                    AddNote(s, SubTone(beat * 0.44, Dsp.Midi(rootMidi[b] + 12), e % 2 == 0 ? 0.22 : 0.16, 0.005, 0.08), at + e * beat * 0.5, 1.0, 0.0);
                // Staccato-Chor (jeder Takt, Betonung 1 und 3.5)
                double[] choirHits = { 0.0, 2.0, 2.75 };
                foreach (double cbeats in choirHits)
                {
                    for (int k = 0; k < 3; k++)
                    {
                        int note = (k == 0) ? ostLow[b] + 12 : (k == 1 ? chordThird[b] + 12 : chordFifth[b] + 12);
                        AddNote(s, Choir(0.55, Dsp.Midi(note), 0.17, 0.025, 0.3, rng, 0), at + cbeats * beat, 1.0, -0.3 + 0.3 * k);
                    }
                }
                // Dissonante hohe Streicher-Tremolo-Fläche (Takte 8-11 und 16-19)
                if ((b >= 8 && b < 12) || b >= 16)
                {
                    if (b % 2 == 0)
                        AddNote(s, TremoloStrings(2 * bar, Dsp.Midi((b >= 16 && b < 18) ? 75 : 74), 0.16, rng), at, 1.0, 0.28);
                    AddNote(s, TremoloStrings(2 * bar, Dsp.Midi(76), 0.06, rng), at + 0.3, 1.0, -0.3);
                }
                // 6) Perkussion: Doppelkick, schwere Taiko, Snare, Hats, Fills
                for (int e = 0; e < 8; e++)
                    AddNote(s, Kick(e % 2 == 0 ? 0.36 : 0.24, 112, 42, 0.13), at + e * beat * 0.5, 1.0, 0.0);
                AddNote(s, Taiko(0.46, 0.80, rng, 0.3), at, 1.0, -0.1);
                AddNote(s, Taiko(0.38, 0.88, rng, 0.26), at + 2.5 * beat, 1.0, 0.15);
                AddNote(s, Snare(0.30, rng), at + beat, 1.0, -0.15);
                AddNote(s, Snare(0.32, rng), at + 3 * beat, 1.0, 0.15);
                for (int e = 0; e < 16; e++)
                    AddNote(s, Hat(e % 4 == 0 ? 0.07 : 0.035, 0.03, rng), at + e * beat * 0.25, 1.0, e % 2 == 0 ? 0.32 : -0.32);
                if (b == 3 || b == 7 || b == 15 || b == 19)
                {
                    for (int f = 0; f < 6; f++)
                        AddNote(s, Taiko(0.2 + 0.04 * f, 1.0 + 0.06 * f, rng, 0.12), at + 3 * beat + f * beat / 6.0, 1.0, (f % 2 == 0) ? -0.3 : 0.3);
                }
                if (b % 4 == 0) AddNote(s, Cymbal(0.28, 2.6, 0.004, rng), at, 1.0, (b % 8 == 0) ? -0.25 : 0.25);
            }

            // Boss-Motiv (Takte 8–15): tiefes Horn + hohe Streicher
            double[][] motif = new double[][] {
                new double[] { 8 * bar + 0 * beat, 2.0, 62 }, new double[] { 8 * bar + 2.0 * beat, 1.0, 65 },
                new double[] { 8 * bar + 3.0 * beat, 1.0, 63 },
                new double[] { 9 * bar + 0 * beat, 3.0, 62 }, new double[] { 9 * bar + 3.0 * beat, 1.0, 57 },
                new double[] { 10 * bar + 0 * beat, 2.0, 62 }, new double[] { 10 * bar + 2.0 * beat, 1.0, 65 },
                new double[] { 10 * bar + 3.0 * beat, 1.0, 68 },
                new double[] { 11 * bar + 0 * beat, 2.0, 69 }, new double[] { 11 * bar + 2.0 * beat, 2.0, 62 },
                new double[] { 12 * bar + 0 * beat, 2.0, 64 }, new double[] { 12 * bar + 2.0 * beat, 1.0, 67 },
                new double[] { 12 * bar + 3.0 * beat, 1.0, 62 },
                new double[] { 13 * bar + 0 * beat, 3.0, 60 }, new double[] { 13 * bar + 3.0 * beat, 1.0, 62 },
                new double[] { 14 * bar + 0 * beat, 2.0, 64 }, new double[] { 14 * bar + 2.0 * beat, 2.0, 67 },
                new double[] { 15 * bar + 0 * beat, 2.0, 64 }, new double[] { 15 * bar + 2.0 * beat, 2.0, 69 },
            };
            foreach (double[] m in motif)
            {
                double d = m[1] * beat;
                AddNote(s, Brass(d + 0.15, Dsp.Midi((int)m[2] - 12), 0.34, 2600, 0.05, 0.3, rng, 0.25), m[0], 1.0, -0.12);
                AddNote(s, Strings(d + 0.15, Dsp.Midi((int)m[2]), 0.26, 4400, 0.07, 0.3, 0.005, 5.4, rng), m[0], 1.0, 0.18);
            }

            // Impacts, Risers, Sirenenschwünge
            double[] impT = { 0.0, 8.0, 16.0, 24.0, 32.0, 38.4 };
            foreach (double tt in impT) AddNote(s, Impact(0.52, 0.92), tt, 1.0, 0.0);
            AddNote(s, Riser(1.6, 0.32, rng), 6.4, 1.0, 0.0);
            AddNote(s, Riser(1.6, 0.30, rng), 14.4, 1.0, 0.0);
            AddNote(s, Riser(1.6, 0.32, rng), 22.4, 1.0, 0.0);
            AddNote(s, Riser(1.6, 0.30, rng), 30.4, 1.0, 0.0);
            AddNote(s, Riser(1.8, 0.34, rng), 38.2, 1.0, 0.0);
            // Aufsteigender Sirenenschwung (Blech) vor Takt 9 und 17
            var siren1 = Brass(2.2, Dsp.Midi(50), 0.24, 3400, 1.4, 0.35, rng, 0.9);
            AddNote(s, siren1, 14.6, 1.0, 0.0);
            var siren2 = Brass(2.2, Dsp.Midi(51), 0.24, 3400, 1.4, 0.35, rng, 0.9);
            AddNote(s, siren2, 30.6, 1.0, 0.0);

            var withRev = Dsp.ReverbStereo(s, 0.70, 0.30, 0.0, 1.0);
            return FinishTrack(withRev, loopSec, true, 0.68, 0.30, 0.5, 0.205, 0.96);
        }

        static double[] BrassSpicc(double dur, double freq, double gain, double bright, Random rng)
        {
            int n = (int)(dur * SR);
            var d = new double[n];
            double p1 = rng.NextDouble(), p2 = rng.NextDouble();
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double env = Math.Min(1.0, t / 0.012) * Math.Exp(-t / (dur * 0.42));
                double v = Dsp.BandSaw(freq * t + p1, freq, 16) + 0.5 * Dsp.BandSaw(freq * 1.007 * t + p2, freq, 12);
                d[i] = v * env * gain * 0.5;
            }
            Dsp.Filter(d, Dsp.LowPass(bright, 0.8));
            Dsp.Filter(d, Dsp.HighPass(freq * 0.5, 0.7));
            var air = NoiseBurstS(0.05, 0.012, 0.001, false, rng);
            Dsp.Filter(air, Dsp.BandPass(1800, 1.0));
            for (int i = 0; i < Math.Min(air.Length, n); i++) d[i] += air[i] * gain * 0.25;
            return d;
        }

        // =====================================================================
        //  6) Siegesmusik – D-Dur, 14 s, einmalig
        // =====================================================================

        public static Stereo VictoryTheme()
        {
            double dur = 14.0;
            var s = new Stereo((int)(dur * SR));
            var rng = new Random(6006);

            // Trommelwirbel + Einsatz
            for (int k = 0; k < 16; k++)
                AddNote(s, Timpani(0.10 + 0.02 * k, Dsp.Midi(50), rng, 0.10), k * 0.045, 1.0, 0.15 - 0.02 * (k % 3));
            AddNote(s, Impact(0.5, 1.0), 0.72, 1.0, 0.0);
            AddNote(s, Cymbal(0.30, 3.0, 0.004, rng), 0.72, 1.0, -0.2);
            AddNote(s, Timpani(0.55, Dsp.Midi(50), rng, 0.35), 0.72, 1.0, 0.0);

            // Fanfare (Blech, kräftig) – D-Dur
            double[][] fan = new double[][] {
                new double[] { 0.72, 0.22, 62 }, new double[] { 0.97, 0.22, 62 }, new double[] { 1.22, 0.26, 62 },
                new double[] { 1.51, 0.48, 69 }, new double[] { 2.02, 0.26, 66 }, new double[] { 2.31, 0.26, 69 },
                new double[] { 2.60, 0.75, 74 }, new double[] { 3.38, 0.30, 71 }, new double[] { 3.70, 0.30, 74 },
                new double[] { 4.03, 0.42, 78 }, new double[] { 4.48, 0.30, 76 }, new double[] { 4.80, 0.30, 78 },
                new double[] { 5.12, 0.32, 74 },
            };
            foreach (double[] m in fan)
            {
                double f = Dsp.Midi((int)m[2]);
                AddNote(s, Brass(m[1] + 0.16, f, 0.42, 3600, 0.028, 0.2, rng, 0.15), m[0], 1.0, -0.15);
                AddNote(s, Brass(m[1] + 0.16, f * 0.5, 0.32, 2600, 0.03, 0.2, rng, 0.15), m[0], 1.0, 0.2);
                AddNote(s, Strings(m[1] + 0.18, f, 0.26, 4800, 0.04, 0.22, 0.004, 5.4, rng), m[0], 1.0, 0.28);
            }
            // Finaler D-Dur-Akkord (ab 5.45 s, klingt bis ~12.5 s aus)
            double[] chord = { 50, 57, 62, 66, 69, 74, 78, 81 };
            for (int k = 0; k < chord.Length; k++)
            {
                double f = Dsp.Midi(chord[k]);
                double pan = -0.5 + k * 0.14;
                AddNote(s, Brass(5.2, f, 0.30, 3400, 0.25, 2.4, rng, 0.2), 5.5, 1.0, pan);
                AddNote(s, Strings(5.2, f, 0.22, 4200, 0.35, 2.2, 0.005, 5.2, rng), 5.5, 1.0, -pan * 0.8);
                AddNote(s, Choir(5.0, f, 0.14, 0.4, 2.2, rng, k % 2), 5.5, 1.0, pan * 0.5);
            }
            AddNote(s, SubTone(6.0, Dsp.Midi(38), 0.36, 0.05, 2.6), 5.5, 1.0, 0.0);
            AddNote(s, Impact(0.5, 1.0), 5.5, 1.0, 0.0);
            // Perkussion: Pauken und Snare-Wirbel
            double[] timp = { 0.72, 1.51, 2.60, 3.38, 4.03, 4.80, 5.50 };
            double[] timpN = { 50, 50, 50, 50, 50, 50, 50 };
            for (int i = 0; i < timp.Length; i++)
                AddNote(s, Timpani(i == timp.Length - 1 ? 0.6 : 0.34, Dsp.Midi((int)timpN[i]), rng, 0.32), timp[i], 1.0, 0.0);
            for (int k = 0; k < 22; k++)
                AddNote(s, Snare(0.08 + 0.012 * k, rng), 4.95 + k * 0.03, 1.0, 0.1 - 0.01 * (k % 3));
            for (int k = 0; k < 10; k++)
                AddNote(s, Snare(0.06, rng), 0.2 + k * 0.05, 1.0, -0.1);
            AddNote(s, Cymbal(0.24, 4.5, 0.004, rng), 5.5, 1.0, 0.2);
            AddNote(s, Cymbal(0.20, 3.0, 1.0, rng), 3.6, 1.0, 0.0);

            var withRev = Dsp.ReverbStereo(s, 0.72, 0.28, 0.0, 1.0);
            return FinishTrack(withRev, dur, false, 0.70, 0.28, 0.6, 0.185, 0.95);
        }

        // =====================================================================
        //  7) Niederlagenmusik – D-Moll, 12 s, einmalig
        // =====================================================================

        public static Stereo DefeatTheme()
        {
            double dur = 12.0;
            var s = new Stereo((int)(dur * SR));
            var rng = new Random(7007);

            AddNote(s, Impact(0.55, 0.9), 0.0, 1.0, 0.0);
            AddNote(s, Cymbal(0.14, 3.0, 1.0, rng), 0.0, 1.0, 0.0);
            // Absteigende Streicherlinie (D4 – C4 – Bb3 – A3) mit dunkler Begleitung
            double[][] line = new double[][] {
                new double[] { 0.15, 1.8, 62 }, new double[] { 1.95, 1.8, 60 },
                new double[] { 3.75, 1.8, 58 }, new double[] { 5.55, 3.6, 57 },
            };
            foreach (double[] m in line)
            {
                AddNote(s, Strings(m[1] + 0.3, Dsp.Midi((int)m[2]), 0.42, 2400, 0.15, 0.6, 0.006, 4.2, rng), m[0], 1.0, 0.1);
                AddNote(s, Strings(m[1] + 0.3, Dsp.Midi((int)m[2] - 12), 0.26, 1800, 0.15, 0.6, 0.005, 4.0, rng), m[0], 1.0, -0.2);
            }
            // Dunkle Pad-Fläche Dm → Bb → A(moll)
            double[] padT = { 0.0, 3.75, 5.55 };
            for (int sec = 0; sec < 3; sec++)
            {
                int[] chord = sec == 0 ? new int[] { 38, 45, 50, 53, 57 } : (sec == 1 ? new int[] { 34, 41, 46, 50, 53 } : new int[] { 33, 41, 45, 48, 52 });
                double len = sec == 0 ? 4.0 : (sec == 1 ? 2.2 : 5.5);
                for (int k = 0; k < chord.Length; k++)
                    AddNote(s, Pad(len + 1.0, Dsp.Midi(chord[k]), 0.15, 900, 0.8, 2.0, rng), padT[sec], 1.0, -0.4 + 0.2 * k);
            }
            AddNote(s, SubTone(6.0, Dsp.Midi(38), 0.36, 0.1, 3.0), 0.0, 1.0, 0.0);
            AddNote(s, SubTone(5.5, Dsp.Midi(33), 0.36, 0.2, 3.0), 5.55, 1.0, 0.0);
            // Trauerndes tiefes Horn
            AddNote(s, Brass(3.2, Dsp.Midi(41), 0.28, 1400, 0.35, 1.2, rng, 0.3), 5.8, 1.0, 0.0);
            AddNote(s, Brass(3.2, Dsp.Midi(38), 0.24, 1200, 0.4, 1.4, rng, 0.3), 6.0, 1.0, 0.15);
            AddNote(s, Choir(4.5, Dsp.Midi(62), 0.14, 1.0, 2.4, rng, 0), 5.8, 1.0, -0.15);
            AddNote(s, Timpani(0.38, Dsp.Midi(38), rng, 0.45), 5.55, 1.0, 0.0);
            AddNote(s, Timpani(0.30, Dsp.Midi(38), rng, 0.4), 8.8, 1.0, 0.0);

            var withRev = Dsp.ReverbStereo(s, 0.78, 0.36, 0.0, 1.0);
            return FinishTrack(withRev, dur, false, 0.74, 0.36, 0.62, 0.165, 0.92);
        }
    }
}
