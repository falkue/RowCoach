import Foundation

/// README.md im Export: für Menschen, Importprogramme und KI-Assistenten. Englisch (verstehen Werkzeuge und Sprachmodelle
/// am besten, gilt in beiden App-Sprachen gleich) mit deutscher Kurzfassung am Anfang. Zahlen (Fahrten, Zeitraum,
/// Optionen) kommen aus dem Kopf des Exports.
public enum ExportReadme {
    public static func make(head: ExportHead, sampleFile: String?) -> String {
        let tz = TimeZone(identifier: head.timeZone) ?? .current
        let day: (Date?) -> String = { d in d.map { ExportBuilder.localDay($0, tz) } ?? "–" }
        let o = head.overview
        let km = String(format: "%.1f", o.totalDistance_m / 1000)
        let hours = String(format: "%.1f", o.totalActiveDuration_s / 3600)
        let exported = ExportBuilder.dateFormatter(tz).string(from: head.exportedAt)
        let period = head.options.period == "all" ? "all workouts" : "last 12 months (from \(day(head.options.periodStart)))"
        let periodDE = head.options.period == "all" ? "alle Fahrten" : "letzte 12 Monate (ab \(day(head.options.periodStart)))"
        let samples = head.options.includesSamples ? "yes" : "no"
        let demo = head.options.includesDemoAndSimulator ? "yes" : "no"
        let csvExample = sampleFile ?? "workouts/2026-11-28_1a2b3c4d.csv"
        let omitted = head.omitted.map { "- **\($0.item)** – \($0.reason)" }.joined(separator: "\n")

        return """
        # RowCoach data export

        **\(head.app.name) \(head.app.version) (build \(head.app.build), edition \(head.app.edition))** · exported \(exported) \
        (time zone \(head.timeZone)) · format `\(head.format)` version \(head.formatVersion)

        | | |
        |---|---|
        | Workouts | \(o.workoutCount) (\(day(o.firstWorkoutAt)) to \(day(o.lastWorkoutAt))) |
        | Total | \(km) km, \(hours) h rowing time |
        | Period | \(period) |
        | Per-second values included | \(samples) |
        | Demo and simulator workouts included | \(demo) |
        | Workouts in the app not exported | \(o.workoutsNotExported) (period or demo/simulator option), \(o.unreadableWorkouts) unreadable |

        ## Kurzfassung (Deutsch)

        Diese ZIP-Datei enthält alle Daten, die RowCoach auf deinem Gerät gespeichert hat: \(o.workoutCount) Fahrten \
        (\(periodDE)), dein Profil, alle Einstellungen, Schwelle und Pulszonen, den Trainingsplan, Bestmarken und \
        Rennergebnisse. `rowcoach-export.json` enthält alles in einer Datei, `rowcoach-export.schema.json` beschreibt \
        jedes Feld, `workouts.csv` ist eine Übersicht für Excel, im Ordner `workouts/` liegen die Sekundenwerte je Fahrt \
        als CSV und als TCX (für Strava, Garmin Connect, TrainingPeaks). Die ausführliche Beschreibung unten ist \
        englisch, damit Programme und KI-Assistenten sie gut verstehen.

        **Gesundheitsdaten:** Die Datei enthält Puls, Gewicht, Geburtsjahr und Antworten auf Gesundheitsfragen. Teile sie \
        nur mit Personen und Diensten, denen du vertraust.

        ## Privacy

        This export contains **health data**: heart rate (per second), maximum and resting heart rate, body weight, \
        birth year and the answers to the pre-test health questions (`threshold.startSafety`). Share it only with people \
        and services you trust. Remove `profile`, `threshold.startSafety` and the `heartRate_bpm` columns before sharing \
        if they are not needed.

        ## Files

        | File | Content |
        |---|---|
        | `README.md` | This description. |
        | `rowcoach-export.json` | Everything in one machine-readable file (UTF-8 JSON): header, profile, settings, threshold, training plan, best efforts, races, courses and all workouts including per-second samples. |
        | `rowcoach-export.schema.json` | JSON Schema (draft 2020-12) of `rowcoach-export.json`; every field has a `description` with meaning, unit and range. |
        | `workouts.csv` | Overview, one row per workout with the key values (opens in Excel, Numbers, pandas). |
        | `workouts/<date>_<id>.csv` | Per-second values of one workout (only with per-second values). |
        | `workouts/<date>_<id>.tcx` | The same workout as Garmin TCX for Strava, Garmin Connect, TrainingPeaks (heart rate, stroke rate as cadence, watts). |

        `<date>` is the local start date, `<id>` the first 8 characters of the workout id (`workouts[].id`); \
        `workouts[].samplesFile` and `workouts[].tcxFile` name the files of each workout.

        ### Conventions

        - **Field names carry their unit** after the underscore: `distance_m` (metres), `time_s` (seconds), \
        `power_w` (watts), `heartRate_bpm`, `strokeRate_spm` (strokes per minute), `pace_s_per_500m` (seconds per \
        500 m), `activeEnergy_kcal`, `bodyWeight_kg`, `decoupling_pct` (percent). The table `units` in the JSON lists \
        all suffixes. Fields without a suffix are counts, flags, ids, text or dimensionless ratios.
        - **Timestamps** are ISO 8601 with the UTC offset of the export time zone, e.g. `2026-11-28T18:05:12+01:00`.
        - **Enumerations are text** (`"origin": "real"`, `"kind": "work"`), explained in the schema and below.
        - **Missing field = not recorded or not applicable** (e.g. no heart-rate strap, no programme). In CSV files an \
        empty cell means the same.
        - CSV: UTF-8, comma separator, `.` as decimal point, header row with the same names as the JSON fields.
        - Rounding: distances 0.1 m, times 0.01–0.1 s, pace 0.01 s, ratios 3 decimals. Watts and heart rate are whole \
        numbers as measured.

        ## How to read it

        Python / pandas:

        ```python
        import json, zipfile
        import pandas as pd

        z = zipfile.ZipFile("RowCoach-Export-YYYY-MM-DD.zip")
        data = json.load(z.open("rowcoach-export.json"))
        rides = pd.read_csv(z.open("workouts.csv"), parse_dates=["start", "end"])
        real = rides[rides.origin == "real"]
        print(real.groupby(real.start.dt.to_period("M")).distance_m.sum() / 1000)  # km per month

        w = data["workouts"][-1]                      # latest workout
        s = pd.DataFrame(w["samples"])                # or: pd.read_csv(z.open(w["samplesFile"]))
        rowing = s[s.strokeRate_spm > 0]              # without pauses
        print(rowing[["power_w", "heartRate_bpm"]].describe())
        ```

        jq (after unzipping):

        ```sh
        jq '.workouts[] | {start, km: (.summary.distance_m/1000), split: .summary.averagePace_s_per_500m}' rowcoach-export.json
        jq '[.workouts[] | select(.origin == "real") | .summary.distance_m] | add' rowcoach-export.json
        jq '.bestEfforts[] | select(.target == "2000m")' rowcoach-export.json
        jq -r '.workouts[] | [.localDate, .metrics.loadPoints] | @csv' rowcoach-export.json
        ```

        Per-second file (`\(csvExample)`):

        ```
        timestamp,time_s,distance_m,pace_s_per_500m,power_w,strokeRate_spm,heartRate_bpm,phaseIndex,phaseKind
        2026-11-28T18:05:13+01:00,1.02,4.1,124.5,181,24,112,0,warmup
        ```

        ## Glossary (rowing terms)

        - **Split / pace (`…pace_s_per_500m`)**: time for 500 m at the current speed, the standard rowing speed unit. \
        `120` = 2:00.0 /500 m. Lower is faster. `0` from the machine means unknown and is exported as a missing value.
        - **Watts (`power_w`)**: power from the Concept2 PM5 (or FTMS machine). On a Concept2 ergometer pace and watts \
        are equivalent: `watts = 2.80 / (pace_s_per_500m / 500)³`; 2:00 /500 m ≈ 203 W, 1:45 ≈ 302 W.
        - **Stroke rate (`strokeRate_spm`)**: strokes per minute. Typical steady rowing 18–24, racing 30–40. \
        `0` = no stroke (pause).
        - **Drag factor**: not recorded by RowCoach.
        - **Distance per stroke (`distancePerStroke_m`), work per stroke (`workPerStroke_j`)**: efficiency of the stroke.
        - **Active duration vs. total duration**: `activeDuration_s` counts rowing time without pauses, \
        `totalDuration_s` the wall-clock time from start to end. A pause starts after `settings.training.autoPauseAfter_s` \
        seconds without a stroke.
        - **Calories**: `machineCalories_kcal` as counted by the PM5 (Concept2 formula for a 175 lb person, including \
        resting metabolism); `activeEnergy_kcal` is RowCoach's weight-adjusted active energy without the resting part \
        (stored with the body weight at the time of the workout, or estimated at export for old workouts, \
        `activeEnergySource`).
        - **Splits (`splits`)**: one entry per 500 m (the last one can be shorter), rowing time without pauses.
        - **Programme / phases (`workoutPlan`, `phases`)**: a structured workout (e.g. 4 × 1000 m with rests) applied \
        to a course. Each phase has `kind` = `warmup`, `work` (interval / load), `rest`, `cooldown` or `other`, start \
        and end in workout time and distance, and whether it was `completed` or `skipped`.
        - **Training plan (`trainingProgram`)**: a multi-week plan (e.g. a 2k preparation). `sessions` are the scheduled \
        workouts with status `planned`, `done` or `skipped`; `workoutId` links to the workout that fulfilled it; \
        `weeks` are the calendar weeks (`run` counts weeks including repeats); `notices` are hints the plan gave \
        (`paceLowered`, `autoPaused`, `referenceImproved` …; `value` = seconds per 500 m for `paceLowered`, pause days \
        for `resumed`, 2000 m time in seconds for `referenceImproved`/`referenceWorse`).
        - **Effort (`effort`)**: Apple's 1–10 scale (1–3 easy, 4–6 moderate, 7–8 hard, 9–10 all out). `userRating` is \
        the rower's own rating after the workout, `appEstimate` the app's estimate (basis `heartRate`, `pace` or `plan`).
        - **Threshold (`threshold`, `metrics.threshold_w`)**: power in watts the rower can hold for roughly 40–60 \
        minutes (comparable to FTP in cycling). `estimates` is the history of all threshold values with their source \
        (`manual2k` entered 2000 m time, `manualPower`, `manualPace`, `timeTrial`, `ramp`, `allOut3min`, `stepHR`, \
        `stepDFA`, `criticalPowerFit`, `ridesAuto`, `legacy2k`) and status (`active`, `candidate`, `rejected`, \
        `superseded`); `uncertainty_pct` is one standard deviation. `details` holds raw intermediate values of the \
        test evaluation (e.g. `t2k` 2000 m time in s, `cp` critical power in W, `wPrime` in J, `hrT` threshold heart \
        rate, `default` = 1 for the app's default value).
        - **Best 2000 m (`profile.best2k_s`)**: reference time over 2000 m; the base pace of all programmes is derived \
        from it (`best2kPace_s_per_500m`). It mirrors the active threshold.
        - **Heart-rate zones (`profile.heartRateZones`)**: five zones; zone 0 is below zone 1. Models: `reserve` \
        (Karvonen: rest + 50/60/70/80/90 % of max − rest, the default), `percentMax` (Concept2: 50/60/70/80/90 % of \
        maximum heart rate), `lthr` (Friel: 70/81/90/94/100 % of threshold heart rate). `…zones_s` fields give \
        seconds per zone.
        - **Power zones (`metrics.powerZones_s`)**: five zones in percent of the threshold power.
        - **Weighted power (`weightedPower_w`)**: 30-s rolling mean, 4th power, mean, 4th root (like normalised \
        power); needs ≥ 5 min. **Intensity factor** = weighted power / threshold. **Load points (`loadPoints`)** = \
        hours × intensity² × 100; one hour at threshold = 100 (like TSS).
        - **Efficiency (`efficiency_w_per_bpm`, `workPerHeartbeat_j`)**: power per heart rate; rises with aerobic \
        fitness when compared across similar workouts (`aerobicComparable` = steady, ≥ 20 min, below 85 % of threshold).
        - **Decoupling (`decoupling_pct`)**: heart-rate drift (Friel): power per heart rate in the first vs. second \
        half of a steady workout; below 5 % suggests good aerobic endurance.
        - **Variability index**: weighted power / average power (1.0 = perfectly steady). **Power variation** = \
        coefficient of variation of the 30-s power in percent.
        - **Heart-rate recovery (`heartRateRecoveryDrop_bpm`)**: mean drop in the 60 s after hard efforts.
        - **Intensity areas (`intensityAreas_s`)**: seconds easy / moderate / hard (80/20 analysis).
        - **Power curve (`powerCurve`)**: best average power for 10 s, 30 s, 1–60 min within the workout.
        - **Best efforts (`bestEfforts`, `metrics.bestEfforts`)**: fastest time over 500 m … marathon (in s) and \
        farthest distance in 30 / 60 min (in m), also as part of longer workouts (like Strava best efforts). Measured \
        on wall-clock time including pauses. Top-level `bestEfforts` are personal records over the exported real \
        workouts (simulator rides never count).
        - **Origin (`origin`)**: `real` = rowed on a rowing machine, `simulator` = demo mode / built-in simulator \
        without a machine, `demo` = generated example workout for testing.

        ## Notes for AI assistants

        Context: RowCoach is an iOS app for the Concept2 RowErg (PM5) and FTMS rowing machines. It records one sample \
        per second, shows a 3D course, runs structured programmes and multi-week training plans, and estimates the \
        rower's threshold. This file is the complete local data of one person.

        Pitfalls:

        - **Pauses have stroke rate 0** (and often power 0, pace missing). Filter `strokeRate_spm > 0` for rowing \
        averages; the summary already excludes pauses (`activeDuration_s`).
        - **Time base of samples**: `time_s` is wall-clock seconds since `start`, *including pauses*; absolute time = \
        `start + time_s` (the CSV has it as `timestamp`). Samples are about 1 Hz but not exactly regular; gaps are \
        possible. `distance_m` is cumulative and can jump back to 0 if the monitor was reset.
        - **Phases** use the same time base (`startTime_s`, `endTime_s`).
        - **Simulator and demo workouts** are marked with `origin`; exclude them from statistics (\(head.options.includesDemoAndSimulator ? "they are included in this export" : "this export already excludes them")).
        - **Implausible heart rate**: `heartRateUnreliable = true` means the heart rate looked wrong (stuck to the stroke \
        rate or too low for the power); ignore heart-rate values and heart-rate metrics of that workout. \
        `heartRateCheck` says whether the app flagged it during the row or the export checked it afterwards. \
        `settings.metrics.heartRateMetricsOff = true` means the rower takes heart-rate lowering medication: do not \
        interpret heart-rate zones or efficiency.
        - **Interrupted workouts** (`interrupted = true`) were recovered after the app was closed; the end may be missing.
        - **Metrics are computed at export time** with the threshold active at export (`metrics.threshold_w`), exactly as \
        the app shows them today. Older workouts were rowed at a different threshold; see `threshold.estimates` for the \
        history. `metrics.unavailable` explains every missing metric (`tooShort`, `noHeartRate`, `noThreshold`, \
        `notSteady`, `heartRateUnreliable`, `heartRateDisabled` …).
        - **Rounding**: values are rounded (see Conventions); sums of rounded splits can differ slightly from totals.
        - **Defaults**: profile and settings values that the rower never changed are the app defaults (`maxHeartRateSource \
        = "default"`, `best2kIsDefault`, `settings.explicitlySet` lists what was set on purpose).
        - **Pace arithmetic**: average pace is not the mean of pace values; compute it as \
        `activeDuration_s / distance_m × 500`. Watts and pace are related by the cube formula above.

        Typical questions this data can answer: training volume per week or month; trend of the 2000 m or 5000 m time; \
        progress of the threshold; split and stroke-rate profile of a race piece; heart-rate drift in long steady rows; \
        whether the easy/hard distribution follows 80/20; how consistently the training plan was followed; which \
        sessions felt hardest (effort) relative to their load points.

        ## What is not included and why

        \(omitted)

        ## Format and versions

        `formatVersion` \(head.formatVersion). New optional fields can appear without a new version; renamed or removed \
        fields increase it. The schema file in this ZIP always matches the JSON in this ZIP.

        """
    }
}
