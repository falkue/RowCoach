import Foundation

/// JSON Schema (Draft 2020-12) von `rowcoach-export.json`, Formatversion 1. Jedes Feld hat eine `description`
/// (Bedeutung, Einheit, Wertebereich); `ExportTests` prüft, dass jedes ausgegebene Feld hier beschrieben ist.
public enum ExportSchema {
    public static let json = #"""
{
  "$schema": "https://json-schema.org/draft/2020-12/schema",
  "$id": "urn:rowcoach:export:1",
  "title": "RowCoach data export",
  "description": "Complete local data of the RowCoach app (iOS, Concept2 RowErg / FTMS rowing machines): profile, settings, threshold, training plan, best efforts, races, courses and all workouts with per-second samples. Field names carry their unit after the underscore (_m metres, _s seconds, _w watts, _bpm beats per minute, _spm strokes per minute, _s_per_500m seconds per 500 m, _kcal, _kg, _j joules, _pct percent). Timestamps are ISO 8601 with UTC offset. A missing optional field means not recorded or not applicable.",
  "type": "object",
  "required": ["format", "formatVersion", "exportedAt", "timeZone", "app", "options", "units", "overview", "profile", "settings", "bestEfforts", "races", "courses", "omitted", "workouts"],
  "properties": {
    "format": {"const": "rowcoach-export", "description": "Format identifier, always 'rowcoach-export'."},
    "formatVersion": {"type": "integer", "minimum": 1, "description": "Version of this format (1). Increases only when fields are renamed or removed."},
    "exportedAt": {"$ref": "#/$defs/dateTime", "description": "Time of the export (ISO 8601 with UTC offset of the export time zone)."},
    "timeZone": {"type": "string", "description": "IANA time zone of the device at export, e.g. 'Europe/Zurich'. All timestamps use its offset; localDate fields use its calendar."},
    "app": {
      "type": "object", "description": "App that wrote the export.",
      "required": ["name", "version", "build", "edition", "language", "platform"],
      "properties": {
        "name": {"type": "string", "description": "App name, 'RowCoach'."},
        "version": {"type": "string", "description": "Marketing version, e.g. '1.0'."},
        "build": {"type": "string", "description": "Build number."},
        "edition": {"enum": ["basic", "dev"], "description": "'basic' = App Store edition without any server connection; 'dev' = development edition with online features (sync, online races, course downloads)."},
        "language": {"type": "string", "description": "App language (ISO 639-1, 'de' or 'en'). Texts such as phase labels are in this language."},
        "platform": {"type": "string", "description": "Operating system, 'iOS'."}
      }
    },
    "options": {
      "type": "object", "description": "Options chosen for this export.",
      "required": ["period", "includesDemoAndSimulator", "includesSamples", "includesTCX"],
      "properties": {
        "period": {"enum": ["all", "lastYear"], "description": "'all' = all workouts, 'lastYear' = workouts of the last 365 days."},
        "periodStart": {"$ref": "#/$defs/dateTime", "description": "Start of the period (only for 'lastYear')."},
        "includesDemoAndSimulator": {"type": "boolean", "description": "true = demo and simulator workouts are included (marked by workouts[].origin)."},
        "includesSamples": {"type": "boolean", "description": "true = per-second samples, RR intervals and per-workout CSV files are included."},
        "includesTCX": {"type": "boolean", "description": "true = a Garmin TCX file per workout is included."}
      }
    },
    "units": {"type": "object", "description": "Unit suffixes used in field names → meaning, e.g. 's_per_500m' → seconds per 500 metres.", "additionalProperties": {"type": "string"}},
    "overview": {
      "type": "object", "description": "Counts and totals of this export.",
      "required": ["workoutCount", "totalDistance_m", "totalActiveDuration_s", "workoutsNotExported", "unreadableWorkouts"],
      "properties": {
        "workoutCount": {"type": "integer", "minimum": 0, "description": "Number of workouts in this export (length of workouts)."},
        "firstWorkoutAt": {"$ref": "#/$defs/dateTime", "description": "Start of the earliest exported workout."},
        "lastWorkoutAt": {"$ref": "#/$defs/dateTime", "description": "Start of the latest exported workout."},
        "totalDistance_m": {"type": "number", "minimum": 0, "description": "Sum of summary.distance_m over all exported workouts, metres."},
        "totalActiveDuration_s": {"type": "number", "minimum": 0, "description": "Sum of summary.activeDuration_s (rowing time without pauses), seconds."},
        "workoutsNotExported": {"type": "integer", "minimum": 0, "description": "Workouts stored in the app but left out by the options (period, demo/simulator)."},
        "unreadableWorkouts": {"type": "integer", "minimum": 0, "description": "Workouts whose stored data could not be read (damaged)."}
      }
    },
    "profile": {"$ref": "#/$defs/profile"},
    "settings": {"$ref": "#/$defs/settings"},
    "threshold": {"$ref": "#/$defs/threshold"},
    "trainingProgram": {"$ref": "#/$defs/trainingProgram"},
    "bestEfforts": {
      "type": "array", "description": "Personal records over the exported real workouts (simulator workouts never count), one per target.",
      "items": {
        "type": "object", "description": "One personal record.",
        "required": ["target", "kind", "distance_m", "time_s", "pace_s_per_500m", "workoutId", "date"],
        "properties": {
          "target": {"type": "string", "description": "Target: '500m', '1000m', '2000m', '5000m', '6000m', '10000m', 'halfMarathon', 'marathon' (distance targets) or '30min', '60min' (time targets)."},
          "kind": {"enum": ["distance", "time"], "description": "'distance' = fastest time over a fixed distance; 'time' = farthest distance in a fixed time."},
          "distance_m": {"type": "number", "description": "Distance in metres (the target for 'distance', the result for 'time')."},
          "time_s": {"type": "number", "description": "Time in seconds (the result for 'distance', the target for 'time'). Measured on wall-clock time including pauses."},
          "pace_s_per_500m": {"type": "number", "description": "Average pace of the effort, seconds per 500 m."},
          "workoutId": {"type": "string", "description": "Id of the workout (workouts[].id) that holds the record; can be part of a longer workout."},
          "date": {"$ref": "#/$defs/dateTime", "description": "Start of that workout."}
        }
      }
    },
    "races": {
      "type": "object", "description": "Own results in races and tournaments (development edition) and online races joined.",
      "required": ["results", "myOnlineRaceIds"],
      "properties": {
        "results": {
          "type": "array", "description": "Own results, oldest first.",
          "items": {
            "type": "object", "description": "One own race result.",
            "required": ["raceId", "courseId", "date", "targetKind", "place", "fieldSize", "distance_m", "finished"],
            "properties": {
              "raceId": {"type": "string", "description": "Race id (matches workouts[].race.raceId)."},
              "tournamentId": {"type": "string", "description": "Tournament id, if the race was part of a tournament."},
              "courseId": {"type": "string", "description": "Course id."},
              "date": {"$ref": "#/$defs/dateTime", "description": "Race start."},
              "targetKind": {"enum": ["distance", "time", "plan"], "description": "Race type: fixed distance, fixed time or a workout programme."},
              "targetDistance_m": {"type": "number", "description": "Race distance in metres (targetKind 'distance')."},
              "targetTime_s": {"type": "number", "description": "Race duration in seconds (targetKind 'time')."},
              "targetPlanId": {"type": "string", "description": "Workout programme id (targetKind 'plan')."},
              "place": {"type": "integer", "minimum": 1, "description": "Own place (1 = winner)."},
              "fieldSize": {"type": "integer", "minimum": 1, "description": "Number of boats in the race, including virtual rowers."},
              "time_s": {"type": "number", "description": "Finish time in seconds (distance races)."},
              "distance_m": {"type": "number", "description": "Distance rowed in metres."},
              "finished": {"type": "boolean", "description": "true = reached the finish."}
            }
          }
        },
        "myOnlineRaceIds": {"type": "array", "items": {"type": "string"}, "description": "Ids of online races the rower created or joined (newest first, at most 50)."}
      }
    },
    "courses": {
      "type": "object", "description": "Courses available in the app (list only; 3D packages are not exported).",
      "required": ["available"],
      "properties": {
        "available": {
          "type": "array", "description": "Courses on this device.",
          "items": {
            "type": "object", "description": "One course.",
            "required": ["id", "title", "bundled"],
            "properties": {
              "id": {"type": "string", "description": "Course id (matches workouts[].course.id)."},
              "title": {"type": "string", "description": "Course title."},
              "bundled": {"type": "boolean", "description": "true = shipped with the app; false = downloaded."},
              "version": {"type": "integer", "description": "Version of a downloaded course package."}
            }
          }
        }
      }
    },
    "omitted": {
      "type": "array", "description": "Data the app stores but deliberately does not export, with the reason.",
      "items": {
        "type": "object", "description": "One omitted item.",
        "required": ["item", "reason"],
        "properties": {
          "item": {"type": "string", "description": "What is missing."},
          "reason": {"type": "string", "description": "Why it is missing."}
        }
      }
    },
    "workouts": {"type": "array", "description": "All exported workouts, oldest first.", "items": {"$ref": "#/$defs/workout"}}
  },
  "$defs": {
    "dateTime": {"type": "string", "format": "date-time", "description": "ISO 8601 timestamp with UTC offset."},
    "zoneSeconds": {"type": "object", "description": "Seconds per zone; keys 'zone0' … 'zone5' (heart rate, zone 0 = below zone 1) or 'zone1' … 'zone5' (power).", "additionalProperties": {"type": "number", "minimum": 0}},
    "profile": {
      "type": "object", "description": "Rower profile: heart rate, body, reference times, appearance in the 3D scene.",
      "required": ["maxHeartRate_bpm", "maxHeartRateSource", "restHeartRate_bpm", "restHeartRateIsDefault", "bodyWeightFromAppleHealth", "best2k_s", "best2kIsDefault", "best2kPace_s_per_500m", "displayName", "appearance", "heartRateZones"],
      "properties": {
        "maxHeartRate_bpm": {"type": "integer", "minimum": 100, "maximum": 240, "description": "Maximum heart rate, beats per minute (default 185 if never set)."},
        "maxHeartRateSource": {"enum": ["manual", "measured", "tanaka", "default"], "description": "Origin of the maximum heart rate: entered, measured in a workout, estimated from age (Tanaka 208 − 0.7 × age) or the app default."},
        "restHeartRate_bpm": {"type": "integer", "minimum": 25, "maximum": 120, "description": "Resting heart rate, beats per minute (default 55)."},
        "restHeartRateIsDefault": {"type": "boolean", "description": "true = never entered, default value."},
        "thresholdHeartRate_bpm": {"type": "integer", "description": "Lactate threshold heart rate (LTHR), beats per minute."},
        "thresholdHeartRateSource": {"type": "string", "description": "Origin of the LTHR: 'manual', 'test30' (30-min test) or 'stepDFA' (step test with DFA alpha1)."},
        "thresholdHeartRateDate": {"$ref": "#/$defs/dateTime", "description": "When the LTHR was set or measured (older than 12 months is ignored by the app)."},
        "birthYear": {"type": "integer", "minimum": 1900, "description": "Birth year (only used for the age-based maximum heart rate)."},
        "bodyWeight_kg": {"type": "number", "minimum": 20, "maximum": 300, "description": "Body weight in kilograms; missing = never entered (the app then assumes 75 kg)."},
        "bodyWeightValidFrom": {"$ref": "#/$defs/dateTime", "description": "Since when the current body weight applies."},
        "bodyWeightFromAppleHealth": {"type": "boolean", "description": "true = the app takes the weight from Apple Health on this device."},
        "bodyWeightAppleHealthMeasuredAt": {"$ref": "#/$defs/dateTime", "description": "Measurement date in Apple Health, if the current weight came from there."},
        "best2k_s": {"type": "number", "exclusiveMinimum": 0, "description": "2000 m reference time in seconds (e.g. 420 = 7:00.0; typically 330–900). Base of all programme pace targets; mirrors the active threshold."},
        "best2kIsDefault": {"type": "boolean", "description": "true = never set, app default."},
        "best2kPace_s_per_500m": {"type": "number", "description": "Base pace derived from best2k_s, seconds per 500 m."},
        "displayName": {"type": "string", "description": "Display name in races (empty = 'Me')."},
        "nationality": {"type": "string", "description": "Nationality, ISO 3166-1 alpha-2 (e.g. 'CH')."},
        "appearance": {
          "type": "object", "description": "Figure and boat in the 3D scene (ids of the app's appearance catalogue).",
          "required": ["characterId", "boatStyleId", "flagOnShirt", "flagOnBoat"],
          "properties": {
            "characterId": {"type": "string", "description": "Figure type id."},
            "skinToneId": {"type": "string", "description": "Skin tone id (Monk Skin Tone scale)."},
            "hairColorId": {"type": "string", "description": "Hair colour id."},
            "shirtColorId": {"type": "string", "description": "Shirt colour id."},
            "hairStyle": {"type": "string", "description": "Hair style id."},
            "build": {"type": "string", "description": "Body build id."},
            "heightScale": {"type": "number", "description": "Relative body height (1 = standard)."},
            "shirtStyle": {"type": "string", "description": "Shirt style id."},
            "legStyle": {"type": "string", "description": "Leg wear id."},
            "beard": {"type": "string", "description": "Beard id."},
            "accessories": {"type": "array", "items": {"type": "string"}, "description": "Accessory ids."},
            "boatStyleId": {"type": "string", "description": "Boat style id."},
            "flagOnShirt": {"type": "boolean", "description": "Show the national flag on the shirt."},
            "flagOnBoat": {"type": "boolean", "description": "Show the national flag on the boat."}
          }
        },
        "heartRateZones": {
          "type": "object", "description": "Heart-rate zones in effect at export.",
          "required": ["model", "basis", "zones"],
          "properties": {
            "model": {"enum": ["reserve", "percentMax", "lthr"], "description": "'reserve' = heart-rate reserve (Karvonen: rest + 50/60/70/80/90 % of (max − rest)); 'percentMax' = 50/60/70/80/90 % of maximum heart rate (Concept2); 'lthr' = 70/81/90/94/100 % of threshold heart rate (Friel)."},
            "basis": {"enum": ["lthr", "reserve", "percentMax", "estimated"], "description": "Why this model applies; 'estimated' = maximum heart rate only estimated."},
            "preferredModel": {"enum": ["reserve", "percentMax", "lthr"], "description": "Model chosen by the rower; missing = automatic (LTHR, then reserve, then % max)."},
            "zones": {
              "type": "array", "description": "Zones 1–5; below zone 1 is zone 0.",
              "items": {
                "type": "object", "description": "One zone.",
                "required": ["zone", "lowerBound_bpm"],
                "properties": {
                  "zone": {"type": "integer", "minimum": 1, "maximum": 5, "description": "Zone number."},
                  "lowerBound_bpm": {"type": "integer", "description": "Lowest heart rate of the zone, beats per minute."},
                  "upperBound_bpm": {"type": "integer", "description": "Highest heart rate of the zone (missing for zone 5)."}
                }
              }
            }
          }
        }
      }
    },
    "settings": {
      "type": "object", "description": "All app settings. Values never changed by the rower are the app defaults (see explicitlySet).",
      "required": ["training", "display", "metrics", "motivation", "app", "devices", "sync", "explicitlySet"],
      "properties": {
        "training": {
          "type": "object", "description": "Settings → Training and Rowing.",
          "required": ["spokenCues", "countdownSound", "coachStyle", "coachFrequency", "autoPauseAfter_s", "paceLineEnabled"],
          "properties": {
            "spokenCues": {"type": "boolean", "description": "Spoken announcements on (main switch for cues and coach)."},
            "countdownSound": {"type": "boolean", "description": "Sound during the start countdown."},
            "coachStyle": {"enum": ["off", "calm", "motivating", "cox"], "description": "Voice coach style: off, matter-of-fact, motivating, coxswain."},
            "coachFrequency": {"enum": ["low", "normal", "high"], "description": "How often the coach speaks."},
            "autoPauseAfter_s": {"type": "number", "minimum": 1, "description": "A pause starts after this many seconds without a stroke."},
            "paceLineEnabled": {"type": "boolean", "description": "Pace line (ghost boat at a target pace) on for free rowing."},
            "paceLineTarget_s_per_500m": {"type": "number", "description": "Last pace-line target, seconds per 500 m; missing = suggested from best2k_s."}
          }
        },
        "display": {
          "type": "object", "description": "Settings → Display and 3D scene.",
          "required": ["sunPosition", "showWattsInsteadOfPace", "sceneQuality", "otherBoats", "otherBoatsDensity"],
          "properties": {
            "sunPosition": {"enum": ["summerAfternoon", "now", "morning", "noon", "evening"], "description": "Sun position of the 3D scene ('now' = local time at the course)."},
            "showWattsInsteadOfPace": {"type": "boolean", "description": "Show watts instead of split in the big tile and for targets."},
            "sceneQuality": {"type": "string", "description": "3D quality: 'auto', 'standard' or 'hoch' (high)."},
            "otherBoats": {"type": "boolean", "description": "Other boats on the water (scenery traffic)."},
            "otherBoatsDensity": {"enum": ["low", "normal"], "description": "Density of the scenery traffic."},
            "courseFilterCountry": {"type": "string", "description": "Country filter of the course list (ISO code)."},
            "courseFilterShape": {"type": "string", "description": "Shape filter of the course list."}
          }
        },
        "metrics": {
          "type": "object", "description": "Settings for metrics and history.",
          "required": ["heartRateMetricsOff", "showSimulatorRides"],
          "properties": {
            "heartRateMetricsOff": {"type": "boolean", "description": "true = heart-rate based metrics switched off (heart-rate lowering medication, e.g. beta blockers): do not interpret heart-rate zones, efficiency or drift."},
            "showSimulatorRides": {"type": "boolean", "description": "Show simulator workouts in the history (test setting)."}
          }
        },
        "motivation": {
          "type": "object", "description": "Weekly goal, pauses, reminders.",
          "required": ["weeklyGoalKind", "weeklyGoalRides", "weeklyGoalMinutes", "successLines", "milestones", "goalPauses", "remindersDeliveredAt"],
          "properties": {
            "weeklyGoalKind": {"enum": ["rides", "minutes"], "description": "Weekly goal as number of workouts or minutes."},
            "weeklyGoalRides": {"type": "integer", "minimum": 0, "description": "Workouts per week (goal kind 'rides')."},
            "weeklyGoalMinutes": {"type": "integer", "minimum": 0, "description": "Minutes per week (goal kind 'minutes')."},
            "weeklyGoalSetAt": {"$ref": "#/$defs/dateTime", "description": "Last change of the weekly goal."},
            "weeklyGoalReviewDismissedAt": {"$ref": "#/$defs/dateTime", "description": "When the suggestion to adjust the goal was dismissed."},
            "successLines": {"type": "boolean", "description": "Show 'what went well' after a workout."},
            "milestones": {"type": "boolean", "description": "Show milestones."},
            "goalPauses": {
              "type": "array", "description": "Pauses of the weekly goal (illness, holidays), last 12 months.",
              "items": {
                "type": "object", "description": "One pause; start and end are whole days, end inclusive.",
                "required": ["id", "start", "end", "reason"],
                "properties": {
                  "id": {"type": "string", "description": "Pause id."},
                  "start": {"$ref": "#/$defs/dateTime", "description": "First day of the pause (start of day)."},
                  "end": {"$ref": "#/$defs/dateTime", "description": "Last day of the pause (start of day, inclusive)."},
                  "reason": {"enum": ["ill", "holiday", "other"], "description": "Reason."}
                }
              }
            },
            "rowingIntention": {
              "type": "object", "description": "'When do you row?': planned days, time and cue for reminders.",
              "required": ["weekdays", "hour", "minute", "cue", "obstaclePlan", "usePlanDays", "remindersOn"],
              "properties": {
                "weekdays": {"type": "array", "items": {"enum": ["monday", "tuesday", "wednesday", "thursday", "friday", "saturday", "sunday"]}, "description": "Planned rowing days."},
                "hour": {"type": "integer", "minimum": 0, "maximum": 23, "description": "Planned hour (local time)."},
                "minute": {"type": "integer", "minimum": 0, "maximum": 59, "description": "Planned minute."},
                "cue": {"enum": ["morning", "lunch", "afterWork", "evening", "none"], "description": "Daily anchor: before breakfast, lunch break, after work, evening, none."},
                "obstaclePlan": {"type": "boolean", "description": "If-then plan 'when tired, row short and easy'."},
                "usePlanDays": {"type": "boolean", "description": "Use the days of an active training plan instead."},
                "remindersOn": {"type": "boolean", "description": "Local notifications on the planned days."}
              }
            },
            "remindersDeliveredAt": {"type": "array", "items": {"$ref": "#/$defs/dateTime"}, "description": "Times of delivered reminders (last 30)."}
          }
        },
        "app": {
          "type": "object", "description": "State of hints and introductions.",
          "required": ["onboardingDone", "profileBannerDismissed", "testDoctorHintShown", "virtualParticipantsInfoSeen", "thresholdRetestCardsDismissedAt"],
          "properties": {
            "onboardingDone": {"type": "boolean", "description": "First-start introduction completed."},
            "profileBannerDismissed": {"type": "boolean", "description": "'Check your profile' banner dismissed."},
            "testDoctorHintShown": {"type": "boolean", "description": "Hint 'consult a doctor before maximal tests' was shown."},
            "virtualParticipantsInfoSeen": {"type": "boolean", "description": "Info about virtual race participants seen."},
            "thresholdRetestCardsDismissedAt": {"type": "object", "additionalProperties": {"$ref": "#/$defs/dateTime"}, "description": "Threshold retest cards → time they were last dismissed."}
          }
        },
        "devices": {
          "type": "object", "description": "Paired devices (without device identifiers).",
          "required": ["rowingMachineKind", "rowingMachinePaired", "heartRateStrapPaired"],
          "properties": {
            "rowingMachineKind": {"enum": ["pm5", "ftms"], "description": "Protocol of the paired rowing machine: Concept2 PM5 or Bluetooth FTMS."},
            "rowingMachinePaired": {"type": "boolean", "description": "A rowing machine is remembered for automatic connection."},
            "heartRateStrapPaired": {"type": "boolean", "description": "A heart-rate strap is remembered for automatic connection."}
          }
        },
        "sync": {
          "type": "object", "description": "Synchronisation and consent.",
          "required": ["iCloudSyncEnabled", "researchConsent"],
          "properties": {
            "iCloudSyncEnabled": {"type": "boolean", "description": "Sync with the rower's private iCloud database (development edition)."},
            "researchConsent": {"type": "boolean", "description": "Consent to anonymised research use of training data (opt-in)."},
            "researchConsentAt": {"$ref": "#/$defs/dateTime", "description": "When the research consent was given or withdrawn."}
          }
        },
        "explicitlySet": {"type": "array", "items": {"type": "string"}, "description": "Setting paths (e.g. 'training.coachStyle') the rower stored explicitly; all others are defaults."}
      }
    },
    "thresholdEstimate": {
      "type": "object", "description": "One threshold value (power the rower can sustain for about 40–60 min, like FTP).",
      "required": ["id", "source", "date", "threshold_w", "thresholdPace_s_per_500m", "uncertainty_pct", "status", "firstOfKind", "notes", "details"],
      "properties": {
        "id": {"type": "string", "description": "Estimate id."},
        "source": {"type": "string", "description": "Source: 'manualPower', 'manualPace', 'manual2k' (entered), 'legacy2k' (old 2000 m time), 'timeTrial', 'ramp', 'allOut3min', 'stepHR', 'stepDFA' (tests), 'criticalPowerFit', 'ridesAuto' (from workouts)."},
        "date": {"$ref": "#/$defs/dateTime", "description": "Date of the test or entry."},
        "threshold_w": {"type": "number", "description": "Threshold power, watts."},
        "thresholdPace_s_per_500m": {"type": "number", "description": "Pace equivalent to threshold_w on a Concept2, seconds per 500 m."},
        "uncertainty_pct": {"type": "number", "minimum": 0, "description": "Uncertainty, one standard deviation in percent."},
        "status": {"enum": ["active", "candidate", "rejected", "superseded"], "description": "'active' = in use; 'candidate' = proposed, waiting for confirmation; 'rejected' = declined; 'superseded' = replaced by a newer value."},
        "testPlanId": {"type": "string", "description": "Workout programme of the test."},
        "workoutId": {"type": "string", "description": "Workout of the test (workouts[].id)."},
        "firstOfKind": {"type": "boolean", "description": "First test of this kind (learning effect, +2 % uncertainty)."},
        "notes": {"type": "array", "items": {"type": "string"}, "description": "Evaluation notes, e.g. 'notAllOut', 'tooFastStart', 'heartRateMissing', 'extrapolated', 'rampTooShort'."},
        "details": {"type": "object", "additionalProperties": {"type": "number"}, "description": "Raw values of the evaluation, e.g. 't2k' 2000 m time (s), 'p' mean power (W), 't' duration (s), 'map' maximal aerobic power (W), 'cp' critical power (W), 'wPrime' (J), 'hrT' threshold heart rate (bpm), 'pace' entered pace (s/500 m), 'default' = 1 for the app default, 'lowered' = 1 after lowering by 3 %."}
      }
    },
    "threshold": {
      "type": "object", "description": "Threshold profile: active threshold, history and test settings.",
      "required": ["activeIsDefault", "exponentB", "rampFactor", "estimates"],
      "properties": {
        "active": {"$ref": "#/$defs/thresholdEstimate", "description": "The threshold in use at export."},
        "activeIsDefault": {"type": "boolean", "description": "true = the active value is the app default (never entered or tested)."},
        "equivalent2k_s": {"type": "number", "description": "2000 m time equivalent to the active threshold, seconds."},
        "exponentB": {"type": "number", "description": "Personal exponent of the power-duration model (default 0.15)."},
        "exponentBSource": {"type": "string", "description": "'default' or 'calibrated'."},
        "rampFactor": {"type": "number", "description": "Threshold / maximal ramp power (default 0.75)."},
        "rampStartAdjust": {"type": "integer", "minimum": -1, "maximum": 1, "description": "Start of the next ramp test: -1 = 10 % lower, +1 = 10 % higher."},
        "preferredTest": {"type": "string", "description": "Preferred test programme id; missing = chosen by profile."},
        "lastRideProposal_w": {"type": "number", "description": "Last declined threshold proposal from workouts, watts."},
        "lastRideProposalAt": {"$ref": "#/$defs/dateTime", "description": "Date of the last proposal from workouts."},
        "rideProposalDeferred_w": {"type": "number", "description": "Proposal postponed with 'not now', watts."},
        "rideProposalDeferredAt": {"$ref": "#/$defs/dateTime", "description": "When it was postponed."},
        "estimates": {"type": "array", "items": {"$ref": "#/$defs/thresholdEstimate"}, "description": "History of threshold values, newest first (at most 100)."},
        "startSafety": {
          "type": "object", "description": "Health questions before the first maximal test (based on PAR-Q+). Sensitive health data.",
          "required": ["answeredAt", "answers", "anyYes", "blocksMaximalTests"],
          "properties": {
            "answeredAt": {"$ref": "#/$defs/dateTime", "description": "When the questions were answered."},
            "answers": {"type": "object", "additionalProperties": {"type": "boolean"}, "description": "Question id → answer yes (true) / no (false). Ids: heart (heart condition), chestPain, dizziness, chronic (chronic illness), medication (medication for heart or blood pressure), supervision (doctor advised supervised exercise only), pregnancy."},
            "anyYes": {"type": "boolean", "description": "At least one question answered with yes."},
            "medicalClearanceAt": {"$ref": "#/$defs/dateTime", "description": "Date of a medical clearance (overrides a yes)."},
            "blocksMaximalTests": {"type": "boolean", "description": "true = the app does not suggest maximal tests."}
          }
        }
      }
    },
    "trainingProgram": {
      "type": "object", "description": "Active multi-week training plan (missing when none is active).",
      "required": ["programId", "startDate", "weekdays", "allowAnyDay", "state", "autoPaused", "paceAdjustment_s_per_500m", "forceDeloadNextWeek", "effortRuleTriggeredAt", "weeks", "sessions", "notices"],
      "properties": {
        "programId": {"type": "string", "description": "Training plan id."},
        "programTitle": {"type": "string", "description": "Training plan title."},
        "startDate": {"$ref": "#/$defs/dateTime", "description": "Start of the plan."},
        "weekdays": {"type": "array", "items": {"enum": ["monday", "tuesday", "wednesday", "thursday", "friday", "saturday", "sunday"]}, "description": "Preferred training days."},
        "allowAnyDay": {"type": "boolean", "description": "Missed sessions may move to any day."},
        "state": {"enum": ["active", "paused", "finished"], "description": "State of the plan."},
        "pausedAt": {"$ref": "#/$defs/dateTime", "description": "When the plan was paused."},
        "autoPaused": {"type": "boolean", "description": "Paused automatically after 10 days without a workout."},
        "finishedAt": {"$ref": "#/$defs/dateTime", "description": "When the plan ended."},
        "paceAdjustment_s_per_500m": {"type": "number", "description": "Pace targets are slower by this many seconds per 500 m (after a pause or high effort)."},
        "forceDeloadNextWeek": {"type": "boolean", "description": "Next week is an easier week."},
        "returnToMainPlan": {
          "type": "object", "description": "Return to the main plan after a re-entry plan.",
          "required": ["programId", "resumeWeek"],
          "properties": {
            "programId": {"type": "string", "description": "Main plan id."},
            "resumeWeek": {"type": "integer", "description": "Week of the main plan to resume."}
          }
        },
        "pendingReference": {
          "type": "object", "description": "New 2000 m reference from a test, waiting for confirmation.",
          "required": ["best2k_s", "previous2k_s", "planId", "date", "isWorse"],
          "properties": {
            "best2k_s": {"type": "number", "description": "2000 m time from the test, seconds."},
            "previous2k_s": {"type": "number", "description": "Previous reference, seconds."},
            "planId": {"type": "string", "description": "Test programme id."},
            "workoutId": {"type": "string", "description": "Workout of the test."},
            "date": {"$ref": "#/$defs/dateTime", "description": "Date of the test."},
            "isWorse": {"type": "boolean", "description": "Slower than the previous reference."}
          }
        },
        "effortRuleTriggeredAt": {"type": "object", "additionalProperties": {"$ref": "#/$defs/dateTime"}, "description": "Effort rules of the plan → last time they triggered."},
        "weeks": {
          "type": "array", "description": "Calendar weeks of the plan.",
          "items": {
            "type": "object", "description": "One plan week in the calendar.",
            "required": ["run", "programId", "week", "cycle", "start", "end", "extendedDays", "repeated", "deload", "rescheduledHard", "closed"],
            "properties": {
              "run": {"type": "integer", "description": "Running number of the calendar week in the plan (counts repeats)."},
              "programId": {"type": "string", "description": "Plan of this week (main or re-entry plan)."},
              "week": {"type": "integer", "description": "Week number within the plan (1 …)."},
              "cycle": {"type": "integer", "description": "Round of an open-ended plan (0 = first)."},
              "start": {"$ref": "#/$defs/dateTime", "description": "First day (start of day)."},
              "end": {"$ref": "#/$defs/dateTime", "description": "Day after the last day (start of day)."},
              "extendedDays": {"type": "integer", "description": "Days the week was extended."},
              "repeated": {"type": "boolean", "description": "Repeat of the previous week."},
              "deload": {"type": "boolean", "description": "Easier variant after high effort."},
              "rescheduledHard": {"type": "integer", "description": "Hard sessions moved into this week."},
              "closed": {"type": "boolean", "description": "Week is over."}
            }
          }
        },
        "sessions": {
          "type": "array", "description": "Scheduled sessions of the plan.",
          "items": {
            "type": "object", "description": "One scheduled session.",
            "required": ["id", "run", "week", "slot", "programId", "workoutPlanId", "originalWorkoutPlanId", "intensity", "originalIntensity", "optional", "event", "note", "status"],
            "properties": {
              "id": {"type": "string", "description": "Session id '<run>-<slot>'."},
              "run": {"type": "integer", "description": "Calendar week (weeks[].run)."},
              "week": {"type": "integer", "description": "Week within the plan."},
              "slot": {"type": "integer", "description": "Session number within the week (1 …)."},
              "programId": {"type": "string", "description": "Plan the session belongs to."},
              "workoutPlanId": {"type": "string", "description": "Workout programme to row (after a swap the easy variant)."},
              "workoutPlanName": {"type": "string", "description": "Name of that programme."},
              "originalWorkoutPlanId": {"type": "string", "description": "Programme according to the plan."},
              "intensity": {"enum": ["easy", "moderate", "hard", "max"], "description": "Intensity of the programme to row."},
              "originalIntensity": {"enum": ["easy", "moderate", "hard", "max"], "description": "Intensity according to the plan."},
              "optional": {"type": "boolean", "description": "Optional session."},
              "event": {"type": "boolean", "description": "Target event (e.g. 2000 m test)."},
              "note": {"type": "string", "description": "Note of the plan."},
              "date": {"$ref": "#/$defs/dateTime", "description": "Scheduled day (start of day); missing = no day."},
              "originalDate": {"$ref": "#/$defs/dateTime", "description": "Originally scheduled day."},
              "status": {"enum": ["planned", "done", "skipped"], "description": "Status."},
              "skipReason": {"enum": ["missed", "noDay", "paused", "alreadyDone"], "description": "Why the session was skipped."},
              "workoutId": {"type": "string", "description": "Workout that fulfilled the session (workouts[].id)."},
              "completedAt": {"$ref": "#/$defs/dateTime", "description": "When it was done."},
              "effort": {"type": "integer", "minimum": 1, "maximum": 10, "description": "Effort 1–10 of that workout (own rating, else the app estimate)."},
              "workPace_s_per_500m": {"type": "number", "description": "Pace of the work phases of that workout, seconds per 500 m."},
              "testEvaluated": {"type": "boolean", "description": "Test already evaluated for the reference."}
            }
          }
        },
        "notices": {
          "type": "array", "description": "Hints the plan showed.",
          "items": {
            "type": "object", "description": "One hint.",
            "required": ["id", "kind", "date"],
            "properties": {
              "id": {"type": "string", "description": "Hint id."},
              "kind": {"enum": ["recoveryCheck", "paceLowered", "retestSuggested", "pauseSuggested", "weekRepeated", "autoPaused", "resumed", "restarted", "referenceImproved", "referenceWorse", "finished"], "description": "Kind of hint."},
              "date": {"$ref": "#/$defs/dateTime", "description": "When it was given."},
              "value": {"type": "number", "description": "Value depending on kind: seconds per 500 m (paceLowered), pause days (resumed), 2000 m time in seconds (referenceImproved, referenceWorse)."},
              "week": {"type": "integer", "description": "Week the hint refers to."}
            }
          }
        }
      }
    },
    "metrics": {
      "type": "object", "description": "Metrics of one workout, computed at export exactly as the app shows them under 'Metrics' (missing values are explained in unavailable).",
      "required": ["heartRateZoneModel", "heartRateCoverage_pct", "aerobicComparable", "powerCurve", "bestEfforts", "unavailable"],
      "properties": {
        "threshold_w": {"type": "number", "description": "Threshold used for the calculation: the active threshold at export (not at the time of the workout), watts."},
        "heartRateZoneModel": {"enum": ["reserve", "percentMax", "lthr"], "description": "Heart-rate zone model used."},
        "heartRateCoverage_pct": {"type": "number", "minimum": 0, "maximum": 100, "description": "Share of rowing time with heart rate, percent."},
        "weightedPower_w": {"type": "number", "description": "Weighted power (30-s rolling mean, 4th power, mean, 4th root; like normalised power), watts. Needs ≥ 5 min."},
        "intensityFactor": {"type": "number", "description": "Weighted power / threshold (1.0 = at threshold)."},
        "loadPoints": {"type": "number", "minimum": 0, "description": "Training load: hours × intensity² × 100; one hour at threshold = 100 (like TSS)."},
        "efficiency_w_per_bpm": {"type": "number", "description": "Weighted power / mean heart rate, watts per bpm. Needs ≥ 10 min and ≥ 80 % heart-rate coverage."},
        "workPerHeartbeat_j": {"type": "number", "description": "Work per heartbeat: efficiency × 60, joules."},
        "decoupling_pct": {"type": "number", "description": "Heart-rate drift (Friel): change of power per heart rate from first to second half of a steady part, percent; < 5 % = good aerobic endurance."},
        "variabilityIndex": {"type": "number", "description": "Weighted power / average power (1.0 = perfectly steady)."},
        "powerVariation_pct": {"type": "number", "description": "Coefficient of variation of the 30-s power, percent."},
        "pacingFirstHalf_s_per_500m": {"type": "number", "description": "Pace of the first half of the distance, seconds per 500 m (≥ 1000 m)."},
        "pacingSecondHalf_s_per_500m": {"type": "number", "description": "Pace of the second half, seconds per 500 m (negative split if faster than the first half)."},
        "distancePerStroke_m": {"type": "number", "description": "Average distance per stroke, metres."},
        "workPerStroke_j": {"type": "number", "description": "Average work per stroke, joules."},
        "heartRateRecoveryDrop_bpm": {"type": "number", "description": "Mean heart-rate drop in the 60 s after hard efforts, bpm."},
        "intervalMeanPower_w": {"type": "number", "description": "Mean power of completed interval repetitions, watts."},
        "intervalFade_pct": {"type": "number", "description": "Power drop from first to last repetition, percent of the first (positive = dropped)."},
        "aerobicComparable": {"type": "boolean", "description": "Steady aerobic workout (≥ 20 min, heart rate, variability index ≤ 1.10, intensity < 0.85), comparable over time for efficiency."},
        "powerZones_s": {"$ref": "#/$defs/zoneSeconds", "description": "Seconds per power zone 1–5 (percent of threshold)."},
        "heartRateZones_s": {"$ref": "#/$defs/zoneSeconds", "description": "Seconds per heart-rate zone 0–5 with the zones at export."},
        "intensityAreas_s": {"type": "object", "additionalProperties": {"type": "number"}, "description": "Seconds 'easy', 'moderate', 'hard' (by power, in work phases by the phase target)."},
        "powerCurve": {
          "type": "array", "description": "Best average power per duration within the workout (10 s, 30 s, 1, 2, 3, 4, 10, 20, 30, 60 min, as long as the workout).",
          "items": {
            "type": "object", "description": "One point of the power curve.",
            "required": ["duration_s", "power_w"],
            "properties": {
              "duration_s": {"type": "number", "description": "Duration, seconds."},
              "power_w": {"type": "number", "description": "Best average power over that duration, watts."}
            }
          }
        },
        "bestEfforts": {"type": "object", "additionalProperties": {"type": "number"}, "description": "Best efforts within this workout: distance targets ('500m' … 'marathon') → time in seconds; time targets ('30min', '60min') → distance in metres."},
        "unavailable": {"type": "object", "additionalProperties": {"type": "string"}, "description": "Metric → reason it is missing: tooShort, noHeartRate, noThreshold, notSteady, tooIntense, structuredWorkout, tooShortDistance, noStrokeRate, noRecoveryPause, noZones, notEnoughEfforts, noIntervals, heartRateDisabled, heartRateUnreliable."}
      }
    },
    "sample": {
      "type": "object", "description": "One sample of the time series (about 1 per second).",
      "required": ["time_s", "distance_m", "power_w", "strokeRate_spm"],
      "properties": {
        "time_s": {"type": "number", "minimum": 0, "description": "Seconds since workout start, wall-clock time including pauses (absolute time = start + time_s)."},
        "distance_m": {"type": "number", "description": "Cumulative distance since start, metres (can restart at 0 if the monitor was reset)."},
        "pace_s_per_500m": {"type": "number", "description": "Current pace, seconds per 500 m; missing = unknown (e.g. during pauses)."},
        "power_w": {"type": "integer", "minimum": 0, "description": "Power, watts (0 in pauses)."},
        "strokeRate_spm": {"type": "integer", "minimum": 0, "description": "Stroke rate, strokes per minute (0 = no stroke, pause)."},
        "heartRate_bpm": {"type": "integer", "minimum": 1, "description": "Heart rate, beats per minute; missing = no heart-rate sensor or no value."}
      }
    },
    "workout": {
      "type": "object", "description": "One workout (row).",
      "required": ["id", "start", "end", "localDate", "origin", "interrupted", "heartRateUnreliable", "heartRateCheck", "device", "summary", "splits", "phases", "sampleCount"],
      "properties": {
        "id": {"type": "string", "description": "Workout id (UUID)."},
        "start": {"$ref": "#/$defs/dateTime", "description": "Start time."},
        "end": {"$ref": "#/$defs/dateTime", "description": "End time."},
        "localDate": {"type": "string", "format": "date", "description": "Calendar day of the start in the export time zone (YYYY-MM-DD)."},
        "origin": {"enum": ["real", "simulator", "demo"], "description": "'real' = rowed on a rowing machine; 'simulator' = demo mode / built-in simulator without a machine; 'demo' = generated example workout. Exclude simulator and demo from statistics."},
        "interrupted": {"type": "boolean", "description": "true = the app was closed during the workout and the workout was recovered; the end can be missing."},
        "heartRateUnreliable": {"type": "boolean", "description": "true = heart rate looked implausible (stuck to the stroke rate or too low for the power); ignore heart-rate values and heart-rate metrics."},
        "heartRateCheck": {"enum": ["flaggedDuringRow", "checkedAtExport", "noHeartRate"], "description": "How heartRateUnreliable was determined: checked by the app during the row, checked afterwards at export (older workouts), or no heart rate recorded."},
        "course": {
          "type": "object", "description": "Course rowed in the 3D scene.",
          "properties": {
            "id": {"type": "string", "description": "Course id."},
            "title": {"type": "string", "description": "Course title at the time of the workout."},
            "length_m": {"type": "number", "description": "Course length, metres."}
          }
        },
        "workoutPlan": {
          "type": "object", "description": "Workout programme (structured workout) applied to the course; missing = free rowing.",
          "required": ["id"],
          "properties": {
            "id": {"type": "string", "description": "Programme id."},
            "name": {"type": "string", "description": "Programme name at the time of the workout."}
          }
        },
        "paceLineTarget_s_per_500m": {"type": "number", "description": "Target pace of the pace line (free rowing), seconds per 500 m."},
        "trainingProgramSession": {
          "type": "object", "description": "Session of a training plan this workout fulfilled.",
          "required": ["programId", "run", "week", "slot"],
          "properties": {
            "programId": {"type": "string", "description": "Training plan id."},
            "run": {"type": "integer", "description": "Calendar week of the plan (trainingProgram.weeks[].run)."},
            "week": {"type": "integer", "description": "Week within the plan."},
            "slot": {"type": "integer", "description": "Session number within the week."}
          }
        },
        "race": {
          "type": "object", "description": "Race this workout belonged to.",
          "properties": {
            "raceId": {"type": "string", "description": "Race id (races.results[].raceId)."},
            "serverId": {"type": "string", "description": "Race server id."},
            "raceDistance_m": {"type": "number", "description": "Race distance if shorter than the course, metres."}
          }
        },
        "device": {
          "type": "object", "description": "Where the data came from.",
          "required": ["source"],
          "properties": {
            "source": {"enum": ["pm5", "simulator"], "description": "'pm5' = real rowing machine (also FTMS machines); 'simulator' = built-in simulator."},
            "machineKind": {"enum": ["pm5", "ftms"], "description": "Protocol of the rowing machine."},
            "machineName": {"type": "string", "description": "Bluetooth name of the rowing machine."},
            "heartRateSensorName": {"type": "string", "description": "Name of the heart-rate sensor."},
            "heartRateSource": {"enum": ["strap", "pm5", "machine"], "description": "Heart rate from a Bluetooth strap, via the PM5 or from the machine (FTMS)."}
          }
        },
        "appVersion": {"type": "string", "description": "App version that recorded the workout."},
        "summary": {
          "type": "object", "description": "Totals and averages of the workout.",
          "required": ["distance_m", "activeDuration_s", "totalDuration_s", "averageSpeed_m_per_s", "averageStrokeRate_spm", "strokeCount", "averagePower_w", "maxPower_w", "machineCalories_kcal", "activeEnergy_kcal", "activeEnergySource", "completedCourse", "pauseCount"],
          "properties": {
            "distance_m": {"type": "number", "minimum": 0, "description": "Distance rowed, metres."},
            "activeDuration_s": {"type": "number", "minimum": 0, "description": "Rowing time without pauses, seconds."},
            "totalDuration_s": {"type": "number", "minimum": 0, "description": "Wall-clock time from start to end including pauses, seconds."},
            "averagePace_s_per_500m": {"type": "number", "description": "Average pace over the rowing time, seconds per 500 m; missing = unknown."},
            "averageSpeed_m_per_s": {"type": "number", "minimum": 0, "description": "Average speed, metres per second."},
            "averageStrokeRate_spm": {"type": "number", "minimum": 0, "description": "Average stroke rate over the rowing time, strokes per minute."},
            "strokeCount": {"type": "integer", "minimum": 0, "description": "Number of strokes."},
            "averagePower_w": {"type": "integer", "minimum": 0, "description": "Average power over the rowing time, watts."},
            "maxPower_w": {"type": "integer", "minimum": 0, "description": "Maximum power, watts."},
            "machineCalories_kcal": {"type": "integer", "minimum": 0, "description": "Calories as counted by the PM5 (Concept2 formula, 175 lb person, including resting metabolism), kcal."},
            "activeEnergy_kcal": {"type": "integer", "minimum": 0, "description": "Active energy adjusted to body weight, without resting metabolism, kcal (as written to Apple Health)."},
            "activeEnergySource": {"enum": ["recorded", "estimatedAtExport"], "description": "'recorded' = stored with the body weight at the time of the workout; 'estimatedAtExport' = older workout, estimated with the current weight."},
            "averageHeartRate_bpm": {"type": "integer", "description": "Average heart rate, bpm."},
            "maxHeartRate_bpm": {"type": "integer", "description": "Maximum heart rate, bpm."},
            "heartRateZones_s": {"$ref": "#/$defs/zoneSeconds", "description": "Seconds per heart-rate zone 0–5 with the zones at the time of the workout."},
            "completedCourse": {"type": "boolean", "description": "Reached the end of the course (or of the race distance)."},
            "pauseCount": {"type": "integer", "minimum": 0, "description": "Number of pauses."}
          }
        },
        "splits": {
          "type": "array", "description": "Split times per 500 m (the last can be shorter), rowing time without pauses.",
          "items": {
            "type": "object", "description": "One split.",
            "required": ["index", "endDistance_m", "length_m", "duration_s", "pace_s_per_500m", "averageStrokeRate_spm", "averagePower_w"],
            "properties": {
              "index": {"type": "integer", "minimum": 1, "description": "Split number (1 …)."},
              "endDistance_m": {"type": "number", "description": "Distance at the end of the split, metres."},
              "length_m": {"type": "number", "description": "Length of the split, metres (normally 500)."},
              "duration_s": {"type": "number", "description": "Rowing time of the split, seconds."},
              "pace_s_per_500m": {"type": "number", "description": "Pace of the split, seconds per 500 m."},
              "averageStrokeRate_spm": {"type": "number", "description": "Average stroke rate, strokes per minute."},
              "averagePower_w": {"type": "integer", "description": "Average power, watts."},
              "averageHeartRate_bpm": {"type": "integer", "description": "Average heart rate, bpm."}
            }
          }
        },
        "phases": {
          "type": "array", "description": "Phases of the workout programme (empty for free rowing).",
          "items": {
            "type": "object", "description": "One phase.",
            "required": ["index", "kind", "label", "startTime_s", "endTime_s", "startDistance_m", "endDistance_m", "duration_s", "distance_m", "completed", "skipped"],
            "properties": {
              "index": {"type": "integer", "minimum": 0, "description": "Phase number in the programme (0 …)."},
              "kind": {"enum": ["warmup", "work", "rest", "cooldown", "other"], "description": "Phase kind: warm-up, work (interval, load), rest, cool-down, other."},
              "label": {"type": "string", "description": "Label shown in the app (app language)."},
              "startTime_s": {"type": "number", "description": "Start, seconds since workout start (same time base as samples)."},
              "endTime_s": {"type": "number", "description": "End, seconds since workout start."},
              "startDistance_m": {"type": "number", "description": "Distance at the start, metres."},
              "endDistance_m": {"type": "number", "description": "Distance at the end, metres."},
              "duration_s": {"type": "number", "description": "Wall-clock duration of the phase, seconds."},
              "distance_m": {"type": "number", "description": "Distance of the phase, metres."},
              "averagePace_s_per_500m": {"type": "number", "description": "Pace over the phase, seconds per 500 m (missing below 10 m)."},
              "averageStrokeRate_spm": {"type": "number", "description": "Average stroke rate, strokes per minute."},
              "averageHeartRate_bpm": {"type": "integer", "description": "Average heart rate, bpm."},
              "completed": {"type": "boolean", "description": "Phase rowed to the end."},
              "skipped": {"type": "boolean", "description": "Phase skipped with the button."}
            }
          }
        },
        "effort": {
          "type": "object", "description": "Effort on Apple's 1–10 scale (1–3 easy, 4–6 moderate, 7–8 hard, 9–10 all out).",
          "properties": {
            "appEstimate": {"type": "integer", "minimum": 1, "maximum": 10, "description": "Estimate of the app."},
            "appEstimateBasis": {"enum": ["heartRate", "pace", "plan"], "description": "Basis of the estimate: heart rate, pace relative to the 2000 m pace, or programme only."},
            "userRating": {"type": "integer", "minimum": 1, "maximum": 10, "description": "Rower's own rating after the workout."},
            "userRatedAt": {"$ref": "#/$defs/dateTime", "description": "When the rower rated it."}
          }
        },
        "metrics": {"$ref": "#/$defs/metrics"},
        "sampleCount": {"type": "integer", "minimum": 0, "description": "Number of samples stored for this workout (also when samples are not exported)."},
        "samplesFile": {"type": "string", "description": "Path of the per-second CSV file in the ZIP, e.g. 'workouts/2026-11-28_1a2b3c4d.csv'."},
        "tcxFile": {"type": "string", "description": "Path of the TCX file in the ZIP."},
        "rrIntervals_s": {"type": "array", "items": {"type": "number"}, "description": "RR intervals (time between heartbeats) from the heart-rate strap in recording order, seconds (for HRV analysis)."},
        "samples": {"type": "array", "items": {"$ref": "#/$defs/sample"}, "description": "Time series, about one sample per second (same values as samplesFile)."}
      }
    }
  }
}
"""#
}
