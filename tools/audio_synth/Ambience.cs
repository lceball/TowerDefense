// Star Fight – Umgebungsklang: Wind, Sturm, Tiefe, Weltraum, Echo-Base-Maschinen.
// Alle Ambience-Schleifen sind nahtlos (periodische Oszillatoren bzw. Kreuzblende am Loop-Ende).
using System;

namespace AudioSynth
{
    public static class Ambience
    {
        const double SR = Dsp.SR;

        /// <summary>Macht einen Puffer der Länge N+F nahtlos: das Ende wird in den Anfang überblendet.</summary>
        public static Stereo MakeLoop(Stereo longBuf, int loopSamples, int fade)
        {
            var o = new Stereo(loopSamples);
            for (int i = 0; i < loopSamples; i++)
            {
                double vl = longBuf.L[i], vr = longBuf.R[i];
                if (i < fade)
                {
                    double k = (double)i / fade;
                    vl = longBuf.L[i] * k + longBuf.L[loopSamples + i] * (1.0 - k);
                    vr = longBuf.R[i] * k + longBuf.R[loopSamples + i] * (1.0 - k);
                }
                o.L[i] = vl; o.R[i] = vr;
            }
            return o;
        }

        public static double[] MakeLoopMono(double[] longBuf, int loopSamples, int fade)
        {
            var o = new double[loopSamples];
            for (int i = 0; i < loopSamples; i++)
            {
                double v = longBuf[i];
                if (i < fade)
                {
                    double k = (double)i / fade;
                    v = longBuf[i] * k + longBuf[loopSamples + i] * (1.0 - k);
                }
                o[i] = v;
            }
            return o;
        }

        /// <summary>Bandbegrenztes Rauschen mit langsam wandernder Mittenfrequenz (Windstimme).</summary>
        static double[] BandNoise(int n, Random rng, double centerF, double centerTo, double q, double oscCycles, double depth)
        {
            var d = new double[n];
            int block = 128;
            double curF = centerF;
            for (int s = 0; s < n; s += block)
            {
                double t = (double)s / Math.Max(1, n);
                double f = centerF * Math.Pow(centerTo / centerF, (0.5 - 0.5 * Math.Cos(Dsp.TWO_PI * oscCycles * t))) * (1.0 + depth * Math.Sin(Dsp.TWO_PI * (oscCycles * 2.0 + 1.0) * t));
                var bp = Dsp.BandPass(Dsp.Clamp(f, 40, 9000), q);
                var lp = Dsp.LowPass(Dsp.Clamp(f * 2.4, 100, 12000), 0.7);
                int e = Math.Min(n, s + block);
                for (int i = s; i < e; i++) d[i] = lp.Tick(bp.Tick(rng.NextDouble() * 2.0 - 1.0));
            }
            return d;
        }

        static double[] ShapeBuffer(int n, double[] noise, double lpFreq, double hpFreq, double gain, Dsp.Biquad extra)
        {
            var d = new double[n];
            Array.Copy(noise, d, n);
            if (hpFreq > 0) Dsp.Filter(d, Dsp.HighPass(hpFreq, 0.7));
            if (lpFreq > 0) Dsp.Filter(d, Dsp.LowPass(lpFreq, 0.7));
            if (extra != null) Dsp.Filter(d, extra);
            for (int i = 0; i < n; i++) d[i] *= gain;
            return d;
        }

        static Stereo FinishStereo(Stereo s, double peak)
        {
            Dsp.NormalizeStereo(s, peak);
            return s;
        }

        static double[] FinishMono(double[] d, double peak)
        {
            Dsp.Normalize(d, peak);
            return d;
        }

        static double[] Gain(double[] d, double g)
        {
            var o = new double[d.Length];
            for (int i = 0; i < d.Length; i++) o[i] = d[i] * g;
            return o;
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
                d[i] = Math.Sin(Dsp.TWO_PI * ph) * env;
            }
            return d;
        }

        // ---------------------------------------------------------------- Wind (leise)

        public static Stereo WindCalm(Random rng)
        {
            double dur = 24.0, xf = 2.0;
            int loopN = (int)(dur * SR), fade = (int)(xf * SR);
            int n = loopN + fade;
            var s = new Stereo(n);
            for (int ch = 0; ch < 2; ch++)
            {
                var r = new Random(101 + ch * 7);
                // Tiefes Windbett (braun, tiefpassig)
                var low = ShapeBuffer(n, Dsp.Brown(n, r), 260, 25, 0.85, null);
                // Mittleres Wehen (zwei wandernde Bandstimmen)
                var mid1 = BandNoise(n, r, 320, 680, 1.4, 2.0, 0.25);
                var mid2 = BandNoise(n, r, 900, 520, 2.2, 3.0, 0.3);
                // Feine Luft / Schneekristalle
                var air = ShapeBuffer(n, Dsp.White(n, r), 5200, 2800, 0.20, null);
                double[] dst = ch == 0 ? s.L : s.R;
                for (int i = 0; i < n; i++)
                {
                    double t = (double)i / SR;
                    double lfo = 0.62 + 0.38 * Math.Sin(Dsp.TWO_PI * (t / dur) * 3.0 + ch * 0.9);
                    double lfo2 = 0.55 + 0.45 * Math.Sin(Dsp.TWO_PI * (t / dur) * 5.0 + 1.7 + ch * 0.5);
                    dst[i] = low[i] * 0.9 + mid1[i] * 1.3 * lfo + mid2[i] * 0.9 * lfo2 + air[i] * (0.5 + 0.5 * Math.Sin(Dsp.TWO_PI * (t / dur) * 7.0 + ch));
                }
            }
            return FinishStereo(MakeLoop(s, loopN, fade), 0.72);
        }

        // ---------------------------------------------------------------- Windböen

        public static Stereo WindGust(Random rng)
        {
            double dur = 16.0, xf = 1.6;
            int loopN = (int)(dur * SR), fade = (int)(xf * SR);
            int n = loopN + fade;
            var s = new Stereo(n);
            double[] gustStart = { 1.6, 5.6, 10.2 };
            double[] gustWidth = { 2.6, 3.4, 2.2 };
            double[] gustAmp = { 0.8, 1.0, 0.7 };
            for (int ch = 0; ch < 2; ch++)
            {
                var r = new Random(211 + ch * 11);
                var body = BandNoise(n, r, 380, 1250, 1.1, 4.0, 0.2);
                var howl = BandNoise(n, r, 620, 1500, 5.0, 4.0, 0.18);
                var hiss = ShapeBuffer(n, Dsp.White(n, r), 4200, 1600, 0.5, null);
                var low = ShapeBuffer(n, Dsp.Brown(n, r), 220, 25, 1.0, null);
                double[] dst = ch == 0 ? s.L : s.R;
                for (int i = 0; i < n; i++)
                {
                    double t = (double)i / SR;
                    double env = 0.10;
                    for (int g = 0; g < gustStart.Length; g++)
                    {
                        double c = gustStart[g] + (ch == 1 ? 0.22 : 0.0);
                        double w = (t - c) / gustWidth[g];
                        env += gustAmp[g] * Math.Exp(-w * w * 2.2);
                    }
                    dst[i] = body[i] * 1.5 * env + howl[i] * 1.1 * env * env + hiss[i] * 0.5 * env * env + low[i] * (0.5 + 0.5 * env);
                }
            }
            return FinishStereo(MakeLoop(s, loopN, fade), 0.74);
        }

        // ---------------------------------------------------------------- Schneesturm

        public static Stereo Blizzard(Random rng)
        {
            double dur = 16.0, xf = 1.6;
            int loopN = (int)(dur * SR), fade = (int)(xf * SR);
            int n = loopN + fade;
            var s = new Stereo(n);
            for (int ch = 0; ch < 2; ch++)
            {
                var r = new Random(331 + ch * 13);
                var dense = ShapeBuffer(n, Dsp.Pink(n, r), 5200, 500, 0.9, Dsp.Peak(1900, 0.7, 4.0));
                var howl = BandNoise(n, r, 520, 1150, 4.0, 2.0, 0.22);
                var hiss = ShapeBuffer(n, Dsp.White(n, r), 7000, 3000, 0.35, null);
                var grain = new double[n];
                // körniger Schnee (schnelles Flackern)
                double acc = 0.0;
                for (int i = 0; i < n; i++)
                {
                    double t = (double)i / SR;
                    double w = r.NextDouble() * 2.0 - 1.0;
                    acc = acc * 0.55 + w * 0.45;
                    double fl = 0.55 + 0.45 * Math.Sin(Dsp.TWO_PI * 13.0 * t + 2.0 * Math.Sin(Dsp.TWO_PI * 3.3 * t));
                    grain[i] = acc * fl;
                }
                Dsp.Filter(grain, Dsp.HighPass(1400, 0.7));
                double[] dst = ch == 0 ? s.L : s.R;
                for (int i = 0; i < n; i++)
                {
                    double t = (double)i / SR;
                    double swell = 0.74 + 0.26 * Math.Sin(Dsp.TWO_PI * (t / dur) * 2.0 + ch * 0.7);
                    dst[i] = dense[i] * swell * 0.9 + howl[i] * 1.2 * swell + hiss[i] * swell + grain[i] * 0.45;
                }
            }
            return FinishStereo(MakeLoop(s, loopN, fade), 0.78);
        }

        // ---------------------------------------------------------------- Tiefe Atmosphäre (Eiswelt)

        public static Stereo DeepBed(Random rng)
        {
            double dur = 20.0;
            int loopN = (int)(dur * SR);
            int n = loopN + (int)(1.5 * SR);
            var s = new Stereo(n);
            // periodische Sub-Dröhnung (ganzzahlige Zyklen pro Loop)
            double[] subs = { 33.05, 41.2, 49.3, 55.0 };
            double[] amps = { 0.55, 0.38, 0.26, 0.2 };
            double[] lfoCyc = { 1.0, 2.0, 3.0, 1.0 };
            for (int ch = 0; ch < 2; ch++)
            {
                double[] dst = ch == 0 ? s.L : s.R;
                for (int i = 0; i < n; i++)
                {
                    double t = (double)i / SR;
                    double v = 0.0;
                    for (int k = 0; k < subs.Length; k++)
                    {
                        double f = subs[k] + ch * 0.05;
                        double lfo = 0.6 + 0.4 * Math.Sin(Dsp.TWO_PI * (t / dur) * lfoCyc[k] + k + ch * 1.1);
                        v += Math.Sin(Dsp.TWO_PI * f * t) * amps[k] * lfo;
                    }
                    dst[i] += v * 0.5;
                }
                var r = new Random(441 + ch * 17);
                var rumble = ShapeBuffer(n, Dsp.Brown(n, r), 130, 20, 1.6, null);
                var moan = BandNoise(n, r, 120, 230, 5.0, 2.0, 0.25);
                var air = ShapeBuffer(n, Dsp.Pink(n, r), 900, 200, 0.35, null);
                for (int i = 0; i < n; i++)
                {
                    double t = (double)i / SR;
                    double m = 0.35 + 0.65 * Math.Pow(0.5 + 0.5 * Math.Sin(Dsp.TWO_PI * (t / dur) * 2.0 + ch * 0.8), 2.0);
                    dst[i] += rumble[i] * 0.9 + moan[i] * 1.8 * m + air[i] * 0.8;
                }
            }
            return FinishStereo(MakeLoop(s, loopN, (int)(1.5 * SR)), 0.7);
        }

        // ---------------------------------------------------------------- Weltraum (Hauptmenü)

        public static Stereo SpaceBed(Random rng)
        {
            double dur = 20.0;
            int loopN = (int)(dur * SR);
            int n = loopN + (int)(1.8 * SR);
            var s = new Stereo(n);
            double[] freqs = { 36.4, 54.6, 72.8, 109.2, 145.8 };
            double[] amps = { 0.5, 0.34, 0.24, 0.14, 0.09 };
            for (int ch = 0; ch < 2; ch++)
            {
                double[] dst = ch == 0 ? s.L : s.R;
                var r = new Random(551 + ch * 19);
                // Drone + luftiger Synth-Pad (langsame Schwellung)
                for (int i = 0; i < n; i++)
                {
                    double t = (double)i / SR;
                    double v = 0.0;
                    for (int k = 0; k < freqs.Length; k++)
                    {
                        double f = freqs[k] + ch * 0.06;
                        double lfo = 0.55 + 0.45 * Math.Sin(Dsp.TWO_PI * (t / dur) * (1.0 + (k % 2)) + k * 1.3 + ch * 0.6);
                        v += Math.Sin(Dsp.TWO_PI * f * t + 0.4 * Math.Sin(Dsp.TWO_PI * 0.15 * t)) * amps[k] * lfo;
                    }
                    dst[i] += v * 0.6;
                }
                // ferner, weicher Pad (Quinten/Akkord) durch Tiefpass
                var pad = new double[n];
                double[] padNotes = { 73.4, 110.0, 146.8, 174.6, 220.0 };
                for (int k = 0; k < padNotes.Length; k++)
                {
                    double f = padNotes[k] * (1.0 + 0.002 * (ch == 0 ? -1 : 1));
                    double ph = k * 0.37 + ch * 0.2;
                    for (int i = 0; i < n; i++)
                    {
                        double t = (double)i / SR;
                        double sw = 0.45 + 0.55 * Math.Sin(Dsp.TWO_PI * (t / dur) * (1.0 + (k % 3)) + k + ch * 0.9);
                        pad[i] += (Dsp.Saw(f * t + ph) * 0.5 + Dsp.Saw(f * 1.004 * t + ph * 0.5) * 0.4) * sw * 0.16;
                    }
                }
                Dsp.Filter(pad, Dsp.LowPass(520, 0.7));
                var air = ShapeBuffer(n, Dsp.Pink(n, r), 2400, 300, 0.3, null);
                for (int i = 0; i < n; i++) dst[i] += pad[i] * 1.1 + air[i] * 0.7;
                // vereinzelte ferne Glanzlichter
                for (int b = 0; b < 4; b++)
                {
                    double at = 2.0 + b * 4.7 + ch * 0.6;
                    double f = 587.33 * (b % 2 == 0 ? 1.0 : 1.5);
                    int len = (int)(2.4 * SR);
                    for (int i = 0; i < len; i++)
                    {
                        double t = (double)i / SR;
                        double env = Math.Min(1.0, t / 0.25) * Math.Exp(-t / 0.8);
                        int idx = (int)(at * SR) + i;
                        if (idx < n) dst[idx] += (Math.Sin(Dsp.TWO_PI * f * t) + 0.4 * Math.Sin(Dsp.TWO_PI * f * 2.0 * t)) * env * 0.06;
                    }
                }
            }
            return FinishStereo(MakeLoop(s, loopN, (int)(1.8 * SR)), 0.72);
        }

        // ---------------------------------------------------------------- Eis-Knistern (Einzelereignis)

        public static double[] IceCreak(Random rng, int variant)
        {
            double dur = 1.5 + 0.3 * variant;
            int n = (int)(dur * SR);
            var d = new double[n];
            double baseF = 520 + 190 * variant;
            int block = 64;
            double ph = 0;
            for (int s = 0; s < n; s += block)
            {
                double t = (double)s / SR;
                double k = t / dur;
                double f = baseF * (1.0 + 0.35 * Math.Sin(Dsp.TWO_PI * (1.2 + 0.3 * variant) * k * 2.0) + 0.12 * Math.Sin(Dsp.TWO_PI * 6.3 * k));
                var bp = Dsp.BandPass(f, 6.5);
                var bp2 = Dsp.BandPass(f * 2.1, 8.0);
                int e = Math.Min(n, s + block);
                for (int i = s; i < e; i++)
                {
                    double tt = (double)i / SR;
                    // Stock-Slip: unregelmäßige Impulskette
                    double rate = 42.0 + 30.0 * Math.Sin(Dsp.TWO_PI * 2.1 * tt + variant);
                    ph += rate / SR;
                    double imp = Math.Pow(Math.Abs(Math.Sin(Dsp.TWO_PI * ph)), 6.0) * (rng.NextDouble() * 0.6 + 0.4);
                    double w = rng.NextDouble() * 2.0 - 1.0;
                    d[i] += (bp.Tick(w) + 0.5 * bp2.Tick(w)) * imp;
                }
            }
            var envbuf = new double[n];
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double k = t / dur;
                double env = Math.Pow(Math.Sin(Math.PI * Dsp.Clamp(k, 0, 1)), 1.3);
                envbuf[i] = d[i] * env;
            }
            // kurzer Eisknack am Anfang und Ende
            var crack = ToneSweep(0.25, 1250, 420, 0.4, 0.0008, 0.025, 0, 0);
            Dsp.Add(envbuf, Gain(crack, 0.22), 1.0, 0.05 * variant);
            var low = ToneSweep(dur, 130, 95, 0.5, 0.1, 0.5, 0, 0);
            Dsp.Add(envbuf, Gain(low, 0.1), 1.0, 0.0);
            Dsp.FadeEdges(envbuf, 0.05, 0.2);
            return FinishMono(Dsp.ReverbMono(envbuf, 0.5, 0.4, 0.2, 0.9), 0.6);
        }

        // ---------------------------------------------------------------- Echo-Base: Generator (3D-Schleife)

        public static double[] Generator(Random rng)
        {
            // Nahtlose Schleife: alle Teiltöne und Rauschanteile sind exakt 8-s-periodisch,
            // 0,4 s Vorlauf lassen die Filter einschwingen.
            double dur = 8.0;
            int n = (int)(dur * SR);
            int pre = (int)(0.4 * SR);
            var ext = new double[n + pre];
            double[] harms = { 60.0, 120.0, 180.0, 240.0, 300.0, 420.0, 50.0, 150.0 };
            double[] amps = { 0.55, 0.5, 0.36, 0.22, 0.14, 0.08, 0.3, 0.18 };
            var fan = BandNoise(n, rng, 520, 640, 1.2, 3.0, 0.15);
            var hiss = ShapeBuffer(n, Dsp.Pink(n, rng), 3600, 900, 0.4, null);
            for (int i = 0; i < ext.Length; i++)
            {
                int idx = ((i - pre) % n + n) % n;
                double t = (double)idx / SR;
                double v = 0.0;
                for (int k = 0; k < harms.Length; k++)
                {
                    double lfo = 0.82 + 0.18 * Math.Sin(Dsp.TWO_PI * (t / dur) * (2.0 + (k % 4)) + k);
                    // Phasenmodulation mit ganzzahligen Zyklen (harm*0.25*dur ist ganzzahlig)
                    v += Math.Sin(Dsp.TWO_PI * harms[k] * t + 0.3 * Math.Sin(Dsp.TWO_PI * harms[k] * 0.25 * t)) * amps[k] * lfo;
                }
                double rough = 0.85 + 0.15 * Math.Sin(Dsp.TWO_PI * 15.0 * t);
                double breathe = 0.7 + 0.3 * Math.Sin(Dsp.TWO_PI * (t / dur) * 2.0);
                ext[i] = v * rough * 0.38 + fan[idx] * 1.1 * breathe + hiss[idx] * 0.35;
            }
            Dsp.Filter(ext, Dsp.HighPass(32, 0.7));
            Dsp.Filter(ext, Dsp.LowPass(5200, 0.7));
            var d = new double[n];
            Array.Copy(ext, pre, d, 0, n);
            return FinishMono(d, 0.78);
        }

        // ---------------------------------------------------------------- Echo-Base: Radar (3D-Schleife)

        public static double[] Radar(Random rng)
        {
            // Nahtlose 6-s-Schleife: Brummen mit ganzzahligen Zyklen + lokale Ping-/Bürstenereignisse,
            // 0,5 s Vorlauf für die Filter.
            double dur = 6.0;
            int n = (int)(dur * SR);
            int pre = (int)(0.5 * SR);
            var loc = new double[n];
            // 4 Umdrehungen: weiches "Ping" + Schleifgeräusch
            for (int p = 0; p < 4; p++)
            {
                double at = p * 1.5 + 0.15;
                int len = (int)(0.9 * SR);
                var ping = new double[len];
                double f0 = p % 2 == 0 ? 740.0 : 988.0;
                for (int i = 0; i < len; i++)
                {
                    double t = (double)i / SR;
                    double env = Math.Min(1.0, t / 0.01) * Math.Exp(-t / 0.16);
                    double ph = f0 * t + 0.004 * f0 * t * t * 2.0;
                    ping[i] = (Math.Sin(Dsp.TWO_PI * ph) + 0.25 * Math.Sin(Dsp.TWO_PI * ph * 2.0)) * env;
                }
                Dsp.Add(loc, ping, 0.24, at);
                int sl = (int)(0.5 * SR);
                var sweep = NoiseBurstLoop(sl, rng);
                Dsp.Filter(sweep, Dsp.BandPass(2300, 2.0));
                for (int i = 0; i < sl; i++)
                {
                    double t = (double)i / SR;
                    sweep[i] *= Math.Pow(Math.Sin(Math.PI * t / 0.5), 2.0);
                }
                Dsp.Add(loc, sweep, 0.10, p * 1.5 + 0.32);
            }
            var ext = new double[n + pre];
            for (int i = 0; i < ext.Length; i++)
            {
                int idx = ((i - pre) % n + n) % n;
                double t = (double)idx / SR;
                double hum = Math.Sin(Dsp.TWO_PI * 90.0 * t) * 0.10 + Math.Sin(Dsp.TWO_PI * 180.0 * t) * 0.05 + Math.Sin(Dsp.TWO_PI * 30.0 * t) * 0.16;
                ext[i] = hum + loc[idx];
            }
            Dsp.Filter(ext, Dsp.LowPass(4800, 0.7));
            var d = new double[n];
            Array.Copy(ext, pre, d, 0, n);
            return FinishMono(d, 0.7);
        }

        static double[] NoiseBurstLoop(int n, Random rng)
        {
            var d = new double[n];
            for (int i = 0; i < n; i++) d[i] = rng.NextDouble() * 2.0 - 1.0;
            return d;
        }

        // ---------------------------------------------------------------- Fernes Raumschiff (3D-Schleife)

        public static double[] ShipFar(Random rng)
        {
            // Nahtlose 12-s-Schleife (ganzzahlige Zyklen, periodisches Rauschen, 0,4 s Vorlauf).
            double dur = 12.0;
            int n = (int)(dur * SR);
            int pre = (int)(0.4 * SR);
            var ext = new double[n + pre];
            double[] sawF = { 44.0, 58.0, 87.0, 116.0 };
            double[] sawA = { 0.5, 0.4, 0.26, 0.14 };
            var roar = ShapeBuffer(n, Dsp.Brown(n, rng), 240, 30, 1.4, null);
            var turbine = BandNoise(n, rng, 290, 360, 4.0, 3.0, 0.1);
            double vibDepth = 0.002;
            for (int i = 0; i < ext.Length; i++)
            {
                int idx = ((i - pre) % n + n) % n;
                double t = (double)idx / SR;
                double v = 0.0;
                for (int k = 0; k < sawF.Length; k++)
                {
                    double f = sawF[k];
                    double lfo = 0.75 + 0.25 * Math.Sin(Dsp.TWO_PI * (t / dur) * (1.0 + k) + k * 1.7);
                    // integrierte Frequenzmodulation (0,5 Hz): bei t=12 s phasenstetig
                    double fmPhase = f * t - (f * vibDepth / (Dsp.TWO_PI * 0.5)) * Math.Cos(Dsp.TWO_PI * 0.5 * t);
                    v += (Math.Sin(Dsp.TWO_PI * f * t) * 0.6 + Dsp.Saw(fmPhase) * 0.4) * sawA[k] * lfo;
                }
                double sw = 0.7 + 0.3 * Math.Sin(Dsp.TWO_PI * (t / dur) * 1.0);
                double whine = Math.Sin(Dsp.TWO_PI * 660.0 * t + 0.6 * Math.Sin(Dsp.TWO_PI * 3.0 * t)) * 0.05 * (0.5 + 0.5 * Math.Sin(Dsp.TWO_PI * (t / dur) * 2.0));
                ext[i] = v * 0.45 + roar[idx] * 0.7 * sw + turbine[idx] * 1.6 * (0.6 + 0.4 * Math.Sin(Dsp.TWO_PI * (t / dur) * 3.0)) + whine;
            }
            Dsp.Filter(ext, Dsp.LowPass(3200, 0.7));
            var d = new double[n];
            Array.Copy(ext, pre, d, 0, n);
            return FinishMono(d, 0.76);
        }
    }
}
