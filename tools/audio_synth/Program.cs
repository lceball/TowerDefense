// Star Fight – Audio-Generator: erzeugt alle Soundeffekte, Umgebungsschleifen und Musikstücke
// als 16-Bit-PCM-WAV (44,1 kHz) unter assets/audio/... . Aufruf:
//   AudioSynth.exe <projektWurzel> [ui|events|weapons|enemies|ambience|music ...]
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Globalization;
using System.IO;
using System.Threading;
using System.Threading.Tasks;

namespace AudioSynth
{
    public static class Program
    {
        public static int Main(string[] args)
        {
            CultureInfo.DefaultThreadCurrentCulture = CultureInfo.InvariantCulture;
            string root = args.Length > 0 ? args[0] : Directory.GetCurrentDirectory();
            var filters = new List<string>();
            for (int i = 1; i < args.Length; i++) filters.Add(args[i].ToLowerInvariant());
            string audioRoot = Path.Combine(root, "assets", "audio");

            var tasks = new List<BuildTask>();
            RegisterUi(tasks);
            RegisterEvents(tasks);
            RegisterWeapons(tasks);
            RegisterEnemies(tasks);
            RegisterAmbience(tasks);
            RegisterMusic(tasks);
            RegisterCombatOverhaul(tasks);

            var sw = Stopwatch.StartNew();
            int done = 0, failed = 0;
            object gate = new object();
            Parallel.ForEach(tasks, new ParallelOptions { MaxDegreeOfParallelism = Math.Max(1, Environment.ProcessorCount - 1) }, t =>
            {
                string filterKey = string.IsNullOrEmpty(t.Filter) ? t.Category : t.Filter;
                if (filters.Count > 0 && !filters.Contains(filterKey)) { Interlocked.Increment(ref done); return; }
                string dir = Path.Combine(audioRoot, t.Category);
                string path = Path.Combine(dir, t.FileName + ".wav");
                try
                {
                    var w = t.Build();
                    double peak = Dsp.PeakStereo(w);
                    double rms = Dsp.RmsStereo(w);
                    Dsp.WriteWavStereo(path, w, 1.0, true);
                    double seconds = (double)w.N / Dsp.SR;
                    lock (gate)
                    {
                        Console.WriteLine(string.Format(CultureInfo.InvariantCulture, "{0,-9} {1,-28} {2,6:F2}s  peak={3:F3} rms={4:F3}", t.Category, t.FileName, seconds, peak, rms));
                    }
                }
                catch (Exception ex)
                {
                    lock (gate) { Console.WriteLine("FEHLER " + t.FileName + ": " + ex); }
                    Interlocked.Increment(ref failed);
                }
                Interlocked.Increment(ref done);
            });
            Console.WriteLine(string.Format(CultureInfo.InvariantCulture, "FERTIG: {0} Dateien in {1:F1}s, Fehler: {2}", done, sw.Elapsed.TotalSeconds, failed));
            return failed == 0 ? 0 : 1;
        }

        public class Built { public Stereo Buf; }
        public class BuildTask { public string Category; public string Filter; public string FileName; public Func<Stereo> Build; }

        // Zusatzaufgaben (Kampfsystem-Overhaul): landen im echten Kategorie-Ordner, lassen sich
        // über den Filter "combat" aber einzeln neu erzeugen (ohne die bestehenden WAVs anzufassen).
        static void AddCombat(List<BuildTask> list, string cat, string name, Func<Random, double[]> fn, int seed)
        {
            list.Add(new BuildTask { Category = cat, Filter = "combat", FileName = name, Build = () => MonoToStereo(fn(new Random(seed))) });
        }

        static void RegisterCombatOverhaul(List<BuildTask> t)
        {
            AddCombat(t, "weapons", "ability_whirl", r => Sfx.AbilityWhirl(r), 301);
            AddCombat(t, "weapons", "ability_force_push", r => Sfx.AbilityForcePush(r), 302);
            AddCombat(t, "weapons", "ability_precision_salvo", r => Sfx.AbilityPrecisionSalvo(r), 303);
            AddCombat(t, "weapons", "ability_ion_emp", r => Sfx.AbilityIonEmp(r), 304);
            AddCombat(t, "weapons", "hit_shield_1", r => Sfx.HitShield(r, 0), 305);
            AddCombat(t, "weapons", "hit_shield_2", r => Sfx.HitShield(r, 1), 306);
            AddCombat(t, "weapons", "hit_scout_1", r => Sfx.HitShield(r, 0), 307);
            AddCombat(t, "enemies", "scout_dash", r => Sfx.ScoutDash(r), 310);
            AddCombat(t, "enemies", "enemy_death_scout_1", r => Sfx.EnemyDeathScout(r, 0), 311);
            AddCombat(t, "enemies", "enemy_death_scout_2", r => Sfx.EnemyDeathScout(r, 1), 312);
            AddCombat(t, "enemies", "shield_activate", r => Sfx.ShieldActivate(r), 313);
            AddCombat(t, "enemies", "shield_overload", r => Sfx.ShieldOverload(r), 314);
            AddCombat(t, "enemies", "repair_weld", r => Sfx.RepairWeld(r), 315);
            AddCombat(t, "events", "boss_phase_shield", r => Sfx.BossPhaseShield(r), 320);
            AddCombat(t, "events", "boss_phase_critical", r => Sfx.BossPhaseCritical(r), 321);
            AddCombat(t, "events", "boss_destroy", r => Sfx.BossDestroy(r), 322);
            AddCombat(t, "events", "event_synergy", r => Sfx.EventSynergy(r), 323);
            AddCombat(t, "ui", "ability_ready", r => Sfx.AbilityReady(r), 324);
        }

        static void Add(List<BuildTask> list, string cat, string name, Func<Random, Stereo> fn, int seed)
        {
            list.Add(new BuildTask { Category = cat, FileName = name, Build = () => fn(new Random(seed)) });
        }
        static void AddMono(List<BuildTask> list, string cat, string name, Func<Random, double[]> fn, int seed)
        {
            list.Add(new BuildTask { Category = cat, FileName = name, Build = () => MonoToStereo(fn(new Random(seed))) });
        }
        static Stereo MonoToStereo(double[] d)
        {
            var s = new Stereo(d.Length);
            Array.Copy(d, s.L, d.Length);
            Array.Copy(d, s.R, d.Length);
            return s;
        }

        static void RegisterUi(List<BuildTask> t)
        {
            string c = "ui";
            AddMono(t, c, "ui_hover", r => Sfx.UiHover(r), 11);
            AddMono(t, c, "ui_click", r => Sfx.UiClick(r), 12);
            AddMono(t, c, "ui_confirm", r => Sfx.UiConfirm(r), 13);
            AddMono(t, c, "ui_back", r => Sfx.UiBack(r), 14);
            AddMono(t, c, "ui_open", r => Sfx.UiOpen(r), 15);
            AddMono(t, c, "ui_close", r => Sfx.UiClose(r), 16);
            AddMono(t, c, "ui_settings_open", r => Sfx.UiSettingsOpen(r), 17);
            AddMono(t, c, "ui_toggle", r => Sfx.UiToggle(r), 18);
            AddMono(t, c, "ui_slider", r => Sfx.UiSlider(r), 19);
            AddMono(t, c, "ui_dropdown", r => Sfx.UiDropdown(r), 20);
            AddMono(t, c, "ui_error", r => Sfx.UiError(r), 21);
            AddMono(t, c, "ui_dialog", r => Sfx.UiDialog(r), 22);
            AddMono(t, c, "ui_select", r => Sfx.UiSelect(r), 23);
            AddMono(t, c, "ui_start", r => Sfx.UiStart(r), 24);
            AddMono(t, c, "ui_quit", r => Sfx.UiQuit(r), 25);
            AddMono(t, c, "ui_pause", r => Sfx.UiPause(r), 26);
            AddMono(t, c, "ui_resume", r => Sfx.UiResume(r), 27);
            AddMono(t, c, "ui_restart", r => Sfx.UiRestart(r), 28);
            AddMono(t, c, "ui_test", r => Sfx.UiTest(r), 29);
            AddMono(t, c, "ui_credits_gain", r => Sfx.UiCreditsGain(r), 30);
            AddMono(t, c, "ui_credits_spend", r => Sfx.UiCreditsSpend(r), 31);

            string e = "events";
            AddMono(t, e, "event_wave_start", r => Sfx.EventWaveStart(r), 41);
            AddMono(t, e, "event_wave_clear", r => Sfx.EventWaveClear(r), 42);
            AddMono(t, e, "event_autostart", r => Sfx.EventAutostart(r), 43);
            AddMono(t, e, "event_boss_appear", r => Sfx.EventBossAppear(r), 44);
            AddMono(t, e, "event_boss_damage", r => Sfx.EventBossDamage(r), 45);
            AddMono(t, e, "event_base_breach", r => Sfx.EventBaseBreach(r), 46);
            AddMono(t, e, "event_victory", r => Sfx.EventVictorySting(r), 47);
            AddMono(t, e, "event_defeat", r => Sfx.EventDefeatSting(r), 48);
            AddMono(t, e, "event_build_tower", r => Sfx.EventBuildTower(r), 49);
            AddMono(t, e, "event_tower_upgrade", r => Sfx.EventTowerUpgrade(r), 50);
            AddMono(t, e, "event_tower_sell", r => Sfx.EventTowerSell(r), 51);
        }

        static void RegisterEvents(List<BuildTask> t)
        {
            // Ereignisklänge werden in RegisterUi mitregistriert (Kategorie "events").
        }

        static void RegisterWeapons(List<BuildTask> t)
        {
            string w = "weapons";
            for (int v = 0; v < 3; v++)
            {
                int vv = v;
                AddMono(t, w, "blaster_shot_" + (v + 1), r => Sfx.BlasterShot(r, vv), 100 + v);
                AddMono(t, w, "blaster_heavy_shot_" + (v + 1), r => Sfx.BlasterHeavyShot(r, vv), 110 + v);
                AddMono(t, w, "ion_shot_" + (v + 1), r => Sfx.IonShot(r, vv), 120 + v);
                AddMono(t, w, "sabre_swing_ahsoka_" + (v + 1), r => Sfx.SabreSwing(r, true, vv), 130 + v);
                AddMono(t, w, "sabre_swing_anakin_" + (v + 1), r => Sfx.SabreSwing(r, false, vv), 140 + v);
            }
            AddMono(t, w, "sabre_throw_ahsoka", r => Sfx.SabreThrow(r, true), 150);
            AddMono(t, w, "sabre_throw_anakin", r => Sfx.SabreThrow(r, false), 151);
            AddMono(t, w, "sabre_ignite_ahsoka", r => Sfx.SabreIgnite(r, true), 152);
            AddMono(t, w, "sabre_ignite_anakin", r => Sfx.SabreIgnite(r, false), 153);
            AddMono(t, w, "sabre_retract_ahsoka", r => Sfx.SabreRetract(r, true), 154);
            AddMono(t, w, "sabre_retract_anakin", r => Sfx.SabreRetract(r, false), 155);
            AddMono(t, w, "sabre_hum_ahsoka", r => SabreHum(r, true), 156);
            AddMono(t, w, "sabre_hum_anakin", r => SabreHum(r, false), 157);
            for (int v = 0; v < 2; v++)
            {
                int vv = v;
                AddMono(t, w, "hit_sabre_" + (v + 1), r => Sfx.HitSabre(r, vv), 160 + v);
                AddMono(t, w, "hit_blaster_trooper_" + (v + 1), r => Sfx.HitBlaster(r, 0, vv), 162 + v);
                AddMono(t, w, "hit_blaster_atst_" + (v + 1), r => Sfx.HitBlaster(r, 1, vv), 164 + v);
                AddMono(t, w, "hit_blaster_atat_" + (v + 1), r => Sfx.HitBlaster(r, 2, vv), 166 + v);
                AddMono(t, w, "hit_ion_" + (v + 1), r => Sfx.HitIon(r, vv), 168 + v);
                AddMono(t, w, "explosion_sabre_" + (v + 1), r => Sfx.ExplosionSabre(r, vv), 170 + v);
                AddMono(t, w, "explosion_artillery_" + (v + 1), r => Sfx.ExplosionArtillery(r, vv), 172 + v);
            }
        }

        static double[] SabreHum(Random rng, bool ahsoka)
        {
            // Nahtlose 2,0-s-Schleife: ganzzahlige Zyklen pro 2 s (Frequenzen Vielfache von 0,5 Hz).
            // 0,4 s Vorlauf lassen die Filter einschwingen; danach ist das Signal exakt periodisch.
            double dur = 2.0;
            int n = (int)(dur * Dsp.SR);
            int pre = (int)(0.4 * Dsp.SR);
            var ext = new double[n + pre];
            double f1 = ahsoka ? 150.0 : 104.0;
            double f2 = f1 * 1.5;
            double f3 = f1 * 0.5;
            for (int i = 0; i < ext.Length; i++)
            {
                double t = (double)((i - pre + n) % n) / Dsp.SR;
                double lfo = 0.86 + 0.14 * Math.Sin(Dsp.TWO_PI * 3.0 * t);
                double lfo2 = 0.9 + 0.1 * Math.Sin(Dsp.TWO_PI * 5.0 * t + 1.0);
                double v = Dsp.Saw(f1 * t) * 0.48 + Dsp.Saw(f2 * t + 0.3) * 0.34 + Dsp.Tri(f3 * t) * 0.45 + Math.Sin(Dsp.TWO_PI * f2 * 2.0 * t) * 0.10;
                ext[i] = v * lfo * lfo2;
            }
            // periodisches Knistern (ganzzahlige Zyklen, phasenstetig)
            double[] hiss = new double[n + pre];
            double hp = 0.0, prev = 0.0;
            for (int i = 0; i < hiss.Length; i++)
            {
                double t = (double)((i - pre + n) % n) / Dsp.SR;
                double w = rng.NextDouble() * 2.0 - 1.0;
                hp = 0.82 * (hp + w - prev);
                prev = w;
                double env = Math.Pow(Math.Abs(Math.Sin(Dsp.TWO_PI * 7.0 * t)), 6.0) * 0.10;
                ext[i] += hp * env;
            }
            Dsp.Filter(ext, Dsp.HighPass(60, 0.7));
            var d = new double[n];
            Array.Copy(ext, pre, d, 0, n);
            Dsp.Normalize(d, 0.8);
            return d;
        }

        static void RegisterEnemies(List<BuildTask> t)
        {
            string e = "enemies";
            for (int v = 0; v < 4; v++)
            {
                int vv = v;
                AddMono(t, e, "step_snow_" + (v + 1), r => Sfx.StepSnow(r, vv), 200 + v);
            }
            for (int v = 0; v < 2; v++)
            {
                int vv = v;
                AddMono(t, e, "armor_clank_" + (v + 1), r => Sfx.ArmorClank(r, vv), 210 + v);
                AddMono(t, e, "step_atst_" + (v + 1), r => Sfx.StepAtSt(r, vv), 212 + v);
                AddMono(t, e, "step_atat_" + (v + 1), r => Sfx.StepAtAt(r, vv), 214 + v);
                AddMono(t, e, "enemy_death_trooper_" + (v + 1), r => Sfx.EnemyDeathTrooper(r, vv), 216 + v);
                AddMono(t, e, "enemy_death_atst_" + (v + 1), r => Sfx.EnemyDeathAtSt(r, vv), 218 + v);
                AddMono(t, e, "enemy_death_atat_" + (v + 1), r => Sfx.EnemyDeathAtAt(r, vv), 220 + v);
                AddMono(t, e, "explosion_trooper_" + (v + 1), r => Sfx.ExplosionTrooper(r, vv), 222 + v);
                AddMono(t, e, "explosion_atst_" + (v + 1), r => Sfx.ExplosionAtSt(r, vv), 224 + v);
            }
            AddMono(t, e, "enemy_motor_atst", r => MotorAtSt(r), 230);
            AddMono(t, e, "enemy_motor_atat", r => MotorAtAt(r), 231);
        }

        static double[] MotorAtSt(Random rng)
        {
            double dur = 2.2;
            int n = (int)(dur * Dsp.SR);
            int pre = (int)(0.3 * Dsp.SR);
            var ext = new double[n + pre];
            double[] harms = { 90.0, 180.0, 270.0, 360.0, 135.0, 45.0 }; // ganzzahlige Zyklen in 2,2 s
            double[] amps = { 0.42, 0.3, 0.2, 0.12, 0.18, 0.35 };
            double[] lfoCyc = { 3, 5, 4, 7, 3, 2 };
            var noise = Dsp.Pink(n, rng);
            Dsp.Filter(noise, Dsp.BandPass(620, 1.1));
            for (int i = 0; i < ext.Length; i++)
            {
                int idx = ((i - pre) % n + n) % n;
                double t = (double)idx / Dsp.SR;
                double v = 0.0;
                for (int k = 0; k < harms.Length; k++)
                {
                    double lfo = 0.78 + 0.22 * Math.Sin(Dsp.TWO_PI * (lfoCyc[k] / dur) * t + k * 1.1);
                    v += (Math.Sin(Dsp.TWO_PI * harms[k] * t) * 0.6 + Dsp.Saw(harms[k] * t) * 0.4) * amps[k] * lfo;
                }
                double wob = 1.0 + 0.05 * Math.Sin(Dsp.TWO_PI * 5.0 * t);
                double nz = noise[idx] * 1.3 * (0.7 + 0.3 * Math.Sin(Dsp.TWO_PI * (2.0 / dur) * 2.0 * t));
                ext[i] = v * wob * 0.45 + nz;
            }
            Dsp.Filter(ext, Dsp.LowPass(3600, 0.7));
            var d = new double[n];
            Array.Copy(ext, pre, d, 0, n);
            Dsp.Normalize(d, 0.74);
            return d;
        }

        static double[] MotorAtAt(Random rng)
        {
            double dur = 2.4;
            int n = (int)(dur * Dsp.SR);
            int pre = (int)(0.3 * Dsp.SR);
            var ext = new double[n + pre];
            double[] harms = { 36.25, 48.75, 60.0, 72.5, 90.0, 120.0 }; // ganzzahlige Zyklen in 2,4 s
            double[] amps = { 0.5, 0.42, 0.34, 0.26, 0.16, 0.1 };
            double[] lfoCyc = { 2, 3, 4, 3, 5, 4 };
            var noise = Dsp.Brown(n, rng);
            Dsp.Filter(noise, Dsp.LowPass(320, 0.8));
            double fw = 1.0 / dur;
            for (int i = 0; i < ext.Length; i++)
            {
                int idx = ((i - pre) % n + n) % n;
                double t = (double)idx / Dsp.SR;
                double v = 0.0;
                for (int k = 0; k < harms.Length; k++)
                {
                    double lfo = 0.76 + 0.24 * Math.Sin(Dsp.TWO_PI * (lfoCyc[k] / dur) * t + k * 0.9);
                    v += (Dsp.Saw(harms[k] * t) * 0.55 + Math.Sin(Dsp.TWO_PI * harms[k] * t) * 0.6) * amps[k] * lfo;
                }
                double growl = 0.82 + 0.18 * Math.Sin(Dsp.TWO_PI * 20.0 * t / dur);
                double whine = Math.Sin(Dsp.TWO_PI * 240.0 * t + 0.8 * Math.Sin(Dsp.TWO_PI * (3.0 * fw) * t)) * 0.05 * (0.6 + 0.4 * Math.Sin(Dsp.TWO_PI * (2.0 * fw) * t));
                ext[i] = v * growl * 0.42 + noise[idx] * 1.6 + whine;
            }
            Dsp.Filter(ext, Dsp.LowPass(1900, 0.7));
            var d = new double[n];
            Array.Copy(ext, pre, d, 0, n);
            Dsp.Normalize(d, 0.8);
            return d;
        }

        static void RegisterAmbience(List<BuildTask> t)
        {
            string a = "ambience";
            Add(t, a, "amb_wind_calm", r => Ambience.WindCalm(r), 301);
            Add(t, a, "amb_wind_gust", r => Ambience.WindGust(r), 302);
            Add(t, a, "amb_blizzard", r => Ambience.Blizzard(r), 303);
            Add(t, a, "amb_deep", r => Ambience.DeepBed(r), 304);
            Add(t, a, "amb_space", r => Ambience.SpaceBed(r), 305);
            AddMono(t, a, "amb_generator", r => Ambience.Generator(r), 306);
            AddMono(t, a, "amb_radar", r => Ambience.Radar(r), 307);
            AddMono(t, a, "amb_ship_far", r => Ambience.ShipFar(r), 308);
            for (int v = 0; v < 3; v++)
            {
                int vv = v;
                AddMono(t, a, "amb_ice_creak_" + (v + 1), r => Ambience.IceCreak(r, vv), 310 + v);
            }
        }

        static void RegisterMusic(List<BuildTask> t)
        {
            string m = "music";
            Add(t, m, "music_menu", r => Music.MenuTheme(), 401);
            Add(t, m, "music_campaign", r => Music.CampaignTheme(), 402);
            Add(t, m, "music_calm", r => Music.GameplayCalm(), 403);
            Add(t, m, "music_combat", r => Music.GameplayCombat(), 404);
            Add(t, m, "music_boss", r => Music.BossTheme(), 405);
            Add(t, m, "music_victory", r => Music.VictoryTheme(), 406);
            Add(t, m, "music_defeat", r => Music.DefeatTheme(), 407);
        }
    }
}
