import Foundation

/// Eine Ruderstrecke aus einem Kartenpaket (`courses/<id>/course.json`, erzeugt von tools/coursebuilder/export.py).
/// Das Format ist bewusst offen und versioniert. Später kennen auch RowServer dieselben Pakete, damit alle
/// Teilnehmenden eines Rennens dieselbe Strecke sehen.
public struct Course: Codable, Equatable, Sendable, Identifiable {
    public var id: String
    public var title: String
    public var region: String
    /// Land als ISO-3166-Code ("CH", "DE"); optional, sonst aus `crs` abgeleitet (siehe `countryCode`)
    public var country: String?
    /// Stadt bzw. Ort für die Gruppierung in der Streckenauswahl (deutscher Name, optional)
    public var city: String?
    /// Pfad der Szene relativ zum Kartenordner, mit Platzhalter `{quality}` (z. B. "zuerichsee-unteres-becken/scene-{quality}.usdz")
    public var scene: String
    public var qualities: [String]
    public var oneWayM: Double
    public var totalM: Double
    public var turns: Int
    /// Rundkurs (geschlossene Linie, `turns == 0`): Ende = Start, im Training schliessen die Runden nahtlos an
    public var loop: Bool?
    public var isLoop: Bool { (loop ?? false) && turns == 0 }
    /// Verhalten am Streckenende im Training, nur Strecken ohne Wende (optional; tools/coursebuilder/end_turns.py,
    /// sonst abgeleitet, siehe `resolvedEndBehavior`)
    public var endBehavior: EndBehavior?
    /// Versatz der Rückfahrtlinie zur Hinfahrt (m, positiv = links der Hinfahrt; optional, Standard 12 m). Strecken
    /// ohne Wende mit `endBehavior` turn: 0 = zurück auf derselben Linie (Flüsse mit Brückenbögen, Kanäle)
    public var returnOffsetM: Double?
    /// Radius der Wendebögen (m; optional, sonst aus der Wendelänge 40 m, ca. 13 m). Kleine Radien = enge Kehre, das
    /// Boot dreht fast auf der Stelle (die Kehre dauert dann trotzdem mindestens 2 × `CourseTrack.minTurnHalf` m)
    public var turnRadiusM: Double?

    /// Was im Training nach dem Ziel einer Strecke ohne Wende geschieht
    public enum EndBehavior: String, Codable, Sendable {
        /// wenden (Birnenkehre wie auf Strecken mit Wende), zurück auf der Rückfahrtlinie, am Start Startkehre
        case turn
        /// Runde: Ende = Start, weiter wie auf einem Rundkurs (kleine Lücken überblendet `LapTrack`)
        case loop
        /// kein Platz zum Wenden: am Ziel aus-, am Start wieder einblenden (`LapTrack.fadeOpacity`)
        case fade
    }

    /// Start und Ziel näher als das (und ähnliche Richtung): Runde statt Wende, wenn `end_behavior` fehlt
    public static let loopGapM = 60.0

    /// `endBehavior`, sonst abgeleitet: Rundkurs bzw. Start nah am Ziel (< `loopGapM`, Richtung < 45° verschieden)
    /// → loop, sonst turn. Strecken mit Wende: immer turn.
    public var resolvedEndBehavior: EndBehavior {
        guard turns == 0 else { return .turn }
        if let endBehavior { return endBehavior }
        if isLoop { return .loop }
        let p = pathXZ.compactMap { $0.count >= 2 ? (x: $0[0], z: $0[1]) : nil }
        guard p.count >= 3 else { return .turn }
        let a = p[0], b = p[p.count - 1]
        guard hypot(b.x - a.x, b.z - a.z) < Self.loopGapM else { return .turn }
        let k = min(10, p.count - 1)
        let d0 = (x: p[k].x - a.x, z: p[k].z - a.z), d1 = (x: b.x - p[p.count - 1 - k].x, z: b.z - p[p.count - 1 - k].z)
        let n = hypot(d0.x, d0.z) * hypot(d1.x, d1.z)
        guard n > 1e-9 else { return .turn }
        return (d0.x * d1.x + d0.z * d1.z) / n >= cos(45 * Double.pi / 180) ? .loop : .turn
    }

    /// Strecke ohne Wende mit `turn` als Strecke mit Wende (hin, Kehre am Ziel, zurück); sonst unverändert.
    /// Grundlage von `LapTrack` und allem, was im Training dieselbe Runde braucht (Verkehr, Rennboote).
    public var withReturnLeg: Course {
        guard turns == 0, resolvedEndBehavior == .turn else { return self }
        var c = self
        c.turns = 1
        c.totalM = 2 * oneWayM
        c.loop = nil
        return c
    }
    /// Ursprung der Szene in LV95 [E0, N0] (Schweizer Pakete; fehlt das Feld, leer)
    public var originLV95: [Double]
    /// Koordinatensystem der Landeskoordinaten, z. B. "EPSG:2056" (LV95) oder "EPSG:25833" (ETRS89/UTM 33N,
    /// Berlin/Brandenburg); optional, ohne Angabe gilt LV95
    public var crs: String?
    /// Ursprung der Szene [E0, N0] im Koordinatensystem `crs` (optional; allgemeine Form von `originLV95`)
    public var origin: [Double]?
    public var lakeLevelM: Double
    /// Mittellinie der Hinfahrt in Szenenkoordinaten [x, z] (Meter; x = Ost, z = −Nord), Abstand ca. 2 m
    public var pathXZ: [[Double]]
    public var attribution: String
    /// Kleine genordete Luftbildkarte für den Navigator (optional; erzeugt von tools/coursebuilder/minimap.py)
    public var minimap: Minimap?
    /// Weiter gefasstes Luftbild für die Streckenauswahl (optional; gleiche Struktur wie `minimap`)
    public var overview: Minimap?
    /// Licht-Varianten der Szene (optional; erzeugt von `export.py --light ambient`), z. B. "ambient": Texturatlanten
    /// der Gebäude und Brücken ohne vorgerechneten Sonnenschatten, für einen Sonnenstand ≠ Bake-Sonne 235°/48°.
    public var lightVariants: [String: LightVariant]?
    /// Verkehr auf dem Wasser: Schiffsarten, Dichte, Bahnen der virtuellen Ruderer und Fahrlinien der Schiffe
    /// (optional; erzeugt von tools/coursebuilder/lanes.py, sonst `TrafficDefaults`)
    public var traffic: CourseTraffic?
    /// Kurzbeschreibung der Strecke (2–3 Sätze, de/en; optional, für die Streckenseite)
    public var description: LocalizedText?
    /// Sehenswürdigkeiten in Fahrreihenfolge der Hinfahrt (optional, für die Streckenseite)
    public var highlights: [CourseHighlight]?
    /// Brücken, unter denen man durchfährt, in Fahrreihenfolge (optional)
    public var bridges: [String]?
    /// Zweite Wasserfarbe (optional, Amazonas: Encontro das Águas, Schwarz- und Weisswasser; amazonas.py): eine
    /// halbdurchsichtige Fläche über dem Wasser der App, siehe `WaterTint`
    public var waterTint: WaterTint?
    /// Wesen im Wasser (optional, Spass): z. B. ["nessie"] auf Loch Ness – taucht hin und wieder neben dem Boot auf
    /// (App: NessieSystem.swift). Unbekannte Namen werden ignoriert.
    public var creatures: [String]?
    /// Art der Szene (optional): "cave" = Höhle (tools/coursebuilder/cave.py) – Licht ist in die Texturen
    /// eingerechnet, die App zeigt sie unbeleuchtet, mit Höhlenlicht und dunklem Wasser statt Sonne und Himmel.
    /// Unbekannte Werte gelten als fehlend (Landschaft unter freiem Himmel).
    public var setting: String?
    /// Höhlenstrecke (`setting` == "cave")
    public var isCave: Bool { setting == "cave" }
    /// Klares Wasser (optional, Höhlen): 0 = undurchsichtig wie bisher … 0,9 = fast durchsichtig; der Grund mit Sand,
    /// Steinen und versunkenen Tropfsteinen ist dann im Kartenpaket gebaut und durch das Wasser zu sehen.
    public var waterClarity: Double?
    /// Höhle mit Tageslicht-Abschnitten (optional, cave.py mit offenen Schluchten): Abschnitte [von, bis] in Metern der
    /// Hinfahrt, die unter der Erde liegen. Dort gilt Höhlenlicht, sonst Sonne und Himmel; dazwischen blendet die App
    /// weich über. Fehlt das Feld bei einer Höhle, liegt die ganze Strecke unter der Erde.
    public var caveSpans: [[Double]]?
    /// Höhle mit Abschnitten unter freiem Himmel (Durchfahrt durch einen Berg)
    public var hasDaylightSections: Bool { isCave && !(caveSpans ?? []).isEmpty }
    /// `waterClarity` auf 0…0,9 begrenzt (0 ohne Angabe)
    public var resolvedWaterClarity: Double { min(max(waterClarity ?? 0, 0), 0.9) }

    /// Farbe (`image`, RGB) und Deckkraft (`alpha`, Graustufen) einer Fläche knapp über dem Wasser, Pfade relativ zum
    /// Kartenordner wie `scene` (die Dateien liegen neben der Szene); Ausschnitt in Szenenkoordinaten
    /// [xmin, zmin, xmax, zmax], zmin (Norden) = Bildoberkante. `roughness` wie beim Wasser (klein = spiegelnd),
    /// `heightM` über der Wasserfläche (Standard 0,02 m, unter dem Band der Tempo-Linie), `flipV` kehrt die
    /// Bildrichtung um (nur zur Not).
    public struct WaterTint: Codable, Equatable, Sendable {
        public var image: String
        public var alpha: String
        public var boundsXZ: [Double]
        public var roughness: Double?
        public var heightM: Double?
        public var flipV: Bool?
        enum CodingKeys: String, CodingKey {
            case image, alpha, roughness
            case boundsXZ = "bounds_xz", heightM = "height_m", flipV = "flip_v"
        }
        public init(image: String, alpha: String, boundsXZ: [Double], roughness: Double? = nil, heightM: Double? = nil,
                    flipV: Bool? = nil) {
            self.image = image
            self.alpha = alpha
            self.boundsXZ = boundsXZ
            self.roughness = roughness
            self.heightM = heightM
            self.flipV = flipV
        }
    }
    /// Bild relativ zum Streckenordner und sein Ausschnitt in Szenenkoordinaten [xmin, zmin, xmax, zmax];
    /// x nach rechts, z (= −Nord) nach unten.
    public struct Minimap: Codable, Equatable, Sendable {
        public var image: String
        public var boundsXZ: [Double]
        enum CodingKeys: String, CodingKey { case image, boundsXZ = "bounds_xz" }
        public init(image: String, boundsXZ: [Double]) { self.image = image; self.boundsXZ = boundsXZ }
    }

    /// Ersatz-Texturen für Teile der Hauptszene: `textures` ist ein Ordner (relativ zum Kartenordner, Platzhalter
    /// `{quality}`) mit `<mesh>.jpg` je Mesh der Gruppen in `replaces` (Namen unter /Scene, z. B. "Buildings",
    /// "Bridges"). Geometrie und UV sind dieselben wie in der Hauptszene derselben Stufe.
    public struct LightVariant: Codable, Equatable, Sendable {
        public var textures: String
        public var qualities: [String]
        public var replaces: [String]
        public init(textures: String, qualities: [String], replaces: [String]) {
            self.textures = textures
            self.qualities = qualities
            self.replaces = replaces
        }
    }

    enum CodingKeys: String, CodingKey {
        case id, title, region, country, city, scene, qualities, turns, loop, attribution, minimap, overview
        case lightVariants = "light_variants"
        case traffic
        case description, highlights, bridges
        case waterTint = "water_tint"
        case creatures, setting, waterClarity = "water_clarity", caveSpans = "cave_spans"
        case endBehavior = "end_behavior", returnOffsetM = "return_offset_m", turnRadiusM = "turn_radius_m"
        case oneWayM = "one_way_m", totalM = "total_m", originLV95 = "origin_lv95"
        case crs, origin
        case lakeLevelM = "lake_level_m", pathXZ = "path_xz"
    }

    /// Land der Strecke: `country`, sonst aus dem Koordinatensystem (LV95 → Schweiz, ETRS89/UTM 32/33 → Deutschland);
    /// nil ohne Bezug (Teststrecke)
    public var countryCode: String? {
        if let country, !country.isEmpty { return country.uppercased() }
        guard !projectedOrigin.isEmpty else { return nil }
        switch coordinateSystem {
        case "EPSG:2056": return "CH"
        case "EPSG:25832", "EPSG:25833": return "DE"
        default: return nil
        }
    }

    /// Flagge als Emoji aus einem ISO-Ländercode ("CH" → 🇨🇭)
    public static func flag(_ countryCode: String) -> String {
        let base: UInt32 = 0x1F1E6 - 65
        let scalars = countryCode.uppercased().unicodeScalars.compactMap { s -> Unicode.Scalar? in
            (65...90).contains(s.value) ? Unicode.Scalar(base + s.value) : nil
        }
        guard scalars.count == 2 else { return "" }
        return String(String.UnicodeScalarView(scalars))
    }

    /// Koordinatensystem der Strecke (`crs`, ohne Angabe "EPSG:2056")
    public var coordinateSystem: String { crs ?? "EPSG:2056" }

    /// Ursprung [E0, N0] in `coordinateSystem`: `origin`, sonst `originLV95` (leer ohne Bezug, z. B. Teststrecke).
    /// Szenenkoordinaten: x = E − E0, z = −(N − N0).
    public var projectedOrigin: [Double] {
        if let o = origin, o.count >= 2 { return o }
        return originLV95
    }

    /// Wie die automatisch erzeugte Form, aber `origin_lv95` darf fehlen (Pakete ausserhalb der Schweiz tragen
    /// `crs` und `origin`); `crs` und `origin` sind optional, damit ältere Pakete unverändert lesbar bleiben.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        title = try c.decode(String.self, forKey: .title)
        region = try c.decode(String.self, forKey: .region)
        country = try c.decodeIfPresent(String.self, forKey: .country)
        city = try c.decodeIfPresent(String.self, forKey: .city)
        scene = try c.decode(String.self, forKey: .scene)
        qualities = try c.decode([String].self, forKey: .qualities)
        oneWayM = try c.decode(Double.self, forKey: .oneWayM)
        totalM = try c.decode(Double.self, forKey: .totalM)
        turns = try c.decode(Int.self, forKey: .turns)
        loop = try c.decodeIfPresent(Bool.self, forKey: .loop)
        originLV95 = try c.decodeIfPresent([Double].self, forKey: .originLV95) ?? []
        crs = try c.decodeIfPresent(String.self, forKey: .crs)
        origin = try c.decodeIfPresent([Double].self, forKey: .origin)
        lakeLevelM = try c.decode(Double.self, forKey: .lakeLevelM)
        pathXZ = try c.decode([[Double]].self, forKey: .pathXZ)
        attribution = try c.decode(String.self, forKey: .attribution)
        minimap = try c.decodeIfPresent(Minimap.self, forKey: .minimap)
        overview = try c.decodeIfPresent(Minimap.self, forKey: .overview)
        lightVariants = try c.decodeIfPresent([String: LightVariant].self, forKey: .lightVariants)
        traffic = try c.decodeIfPresent(CourseTraffic.self, forKey: .traffic)
        // Inhalte der Streckenseite: tolerant, ein Fehler darin macht die Strecke nie unlesbar
        description = try? c.decodeIfPresent(LocalizedText.self, forKey: .description)
        highlights = (try? c.decodeIfPresent([Lossy<CourseHighlight>].self, forKey: .highlights))?.compactMap(\.value)
        bridges = try? c.decodeIfPresent([String].self, forKey: .bridges)
        waterTint = try? c.decodeIfPresent(WaterTint.self, forKey: .waterTint)   // tolerant wie die Streckenseite
        creatures = try? c.decodeIfPresent([String].self, forKey: .creatures)
        setting = try? c.decodeIfPresent(String.self, forKey: .setting)
        let clarity = try? c.decodeIfPresent(Double.self, forKey: .waterClarity)
        waterClarity = clarity.flatMap { $0.isFinite ? $0 : nil }
        caveSpans = (try? c.decodeIfPresent([[Double]].self, forKey: .caveSpans))?.filter { $0.count == 2 && $0[0] < $0[1] }
        // tolerant: unbekannte Werte (künftige Verhalten) gelten als fehlend, dann abgeleitet
        endBehavior = try? c.decodeIfPresent(EndBehavior.self, forKey: .endBehavior)
        let offset = try? c.decodeIfPresent(Double.self, forKey: .returnOffsetM)
        returnOffsetM = offset.flatMap { $0.isFinite ? $0 : nil }
        let radius = try? c.decodeIfPresent(Double.self, forKey: .turnRadiusM)
        turnRadiusM = radius.flatMap { $0 > 0 && $0.isFinite ? $0 : nil }
    }

    public init(id: String, title: String, region: String = "", scene: String = "", qualities: [String] = [],
                oneWayM: Double, totalM: Double, turns: Int = 1, originLV95: [Double] = [], lakeLevelM: Double = 0,
                pathXZ: [[Double]], attribution: String = "", minimap: Minimap? = nil, overview: Minimap? = nil,
                crs: String? = nil, origin: [Double]? = nil, country: String? = nil, city: String? = nil) {
        self.id = id
        self.country = country
        self.city = city
        self.title = title
        self.region = region
        self.scene = scene
        self.qualities = qualities
        self.oneWayM = oneWayM
        self.totalM = totalM
        self.turns = turns
        self.originLV95 = originLV95
        self.crs = crs
        self.origin = origin
        self.lakeLevelM = lakeLevelM
        self.pathXZ = pathXZ
        self.attribution = attribution
        self.minimap = minimap
        self.overview = overview
    }

    public func scenePath(quality: String) -> String { scene.replacingOccurrences(of: "{quality}", with: quality) }

    /// Texturordner der Licht-Variante `id` in der Stufe `quality`, nil wenn es sie in dieser Stufe nicht gibt
    /// (die Atlanten passen nur zur Geometrie derselben Stufe).
    public func lightVariantPath(_ id: String, quality: String) -> String? {
        guard let v = lightVariants?[id], v.qualities.contains(quality) else { return nil }
        return v.textures.replacingOccurrences(of: "{quality}", with: quality)
    }

    /// Liest eine `course.json`.
    public static func decode(_ data: Data) throws -> Course {
        try JSONDecoder().decode(Course.self, from: data)
    }

    /// Gerade Teststrecke ab (0, 0) in Richtung `heading` (0 = Norden/−z), Punktabstand 2 m, mit einer Wende.
    /// Für Tests und als eingebaute Strecke, wenn kein Kartenpaket vorhanden ist.
    public static func straight(id: String = "teststrecke", title: String = "Teststrecke",
                                oneWay: Double = 1000, heading: Double = 0) -> Course {
        let n = max(Int((oneWay / 2).rounded()), 1)
        let dx = -sin(heading), dz = -cos(heading)
        let pts = (0...n).map { i -> [Double] in
            let s = oneWay * Double(i) / Double(n)
            return [dx * s, dz * s]
        }
        return Course(id: id, title: title, region: String(localized: "Ohne Landschaft"), oneWayM: oneWay, totalM: 2 * oneWay,
                      turns: 1, pathXZ: pts)
    }
}

/// Lage des Boots auf der Strecke zu einer geruderten Distanz.
public struct TrackPose: Equatable, Sendable {
    /// Szenenkoordinaten (Meter), y = 0 ist die Wasseroberfläche
    public var x: Double
    public var z: Double
    /// Fahrtrichtung als Winkel um die y-Achse (rad); 0 = Blick in −z (Norden), positiv = gegen den Uhrzeigersinn
    /// (von oben gesehen). Richtungsvektor = (−sin heading, −cos heading) in (x, z).
    public var heading: Double
    /// 0 = Hinfahrt, 1 = Rückfahrt (Wechsel in der Mitte der Wende)
    public var leg: Int
    /// 0…1 über die ganze Strecke
    public var progress: Double
    public var remaining: Double
    public var finished: Bool

    public init(x: Double, z: Double, heading: Double, leg: Int, progress: Double, remaining: Double, finished: Bool) {
        self.x = x
        self.z = z
        self.heading = heading
        self.leg = leg
        self.progress = progress
        self.remaining = remaining
        self.finished = finished
    }
}

/// Rechnet geruderte Distanz in Position und Richtung auf der Strecke um (hin, Wende, zurück).
///
/// - Hinfahrt: auf der Mittellinie `pathXZ`.
/// - Rückfahrt: dieselbe Linie, `returnOffset` Meter versetzt, und zwar rechts in Fahrtrichtung der Rückfahrt
///   (= links der Hinfahrt). Negativer Versatz legt die Rückfahrt auf die andere Seite.
/// - Wende: belegt die Distanz [L − turnBlend, L + turnBlend] um den Wendepunkt L. Das Boot fährt eine
///   „Birnenkehre“ aus drei Kreisbögen mit gleichem Radius (kurz weg, grosser Bogen, zurück auf die Rückfahrtlinie).
///   Position und Richtung sind dabei stetig; die Richtung dreht gleichmässig mit 1/Radius pro Meter.
///   Der Radius ergibt sich aus `turnBlend` (Standard 40 m → ca. 13 m Radius); ist `turnBlend` kleiner als ein
///   Halbkreis mit Durchmesser `returnOffset` erlaubt, wird der Halbkreis verwendet. `course.turnRadiusM` legt den
///   Radius fest (enge Kehre); die Wende belegt dann trotzdem mindestens 2 × `minTurnHalf` m Ruderdistanz (das Boot
///   dreht langsamer, fast auf der Stelle). Versatz 0 (`course.returnOffsetM`): zurück auf derselben Linie.
/// - Versatz und Radius: Argumente, sonst `course.returnOffsetM` bzw. `course.turnRadiusM`, sonst 12 m bzw. aus
///   `turnBlend`.
/// - Die Gesamtlänge entspricht `course.oneWayM` (bzw. der Linienlänge, falls 0) mal 2. Kleine Abweichungen
///   zwischen Linienlänge und `oneWayM` werden proportional verteilt.
/// - `turns == 0`: Strecke nur in eine Richtung, ohne Wende.
public struct CourseTrack: Sendable {
    public let course: Course
    public let returnOffset: Double
    public let turnBlend: Double
    /// Tatsächlicher Radius der Wendebögen (m)
    public let turnRadius: Double
    /// Länge einer Richtung (m Ruderdistanz)
    public let oneWayLength: Double
    /// Länge der ganzen Strecke (m Ruderdistanz)
    public let totalLength: Double

    private struct V: Sendable { var x: Double; var z: Double }

    private let pts: [V]
    private let cum: [Double]
    /// geglättete Tangenten an den Stützpunkten (Mittel der angrenzenden Segmente)
    private let tangents: [V]
    private let geoLength: Double
    /// halbe Wendelänge in Ruderdistanz (Wende = [L − turnHalf, L + turnHalf])
    private let turnHalf: Double
    private let turnAlpha: Double
    private let hasTurn: Bool

    /// kürzeste halbe Wendelänge (m Ruderdistanz): enge Kehren werden nicht in wenigen Metern herumgerissen
    public static let minTurnHalf = 15.0

    public init(course: Course, returnOffset: Double? = nil, turnBlend: Double = 40) {
        self.course = course
        let returnOffset = returnOffset ?? course.returnOffsetM ?? 12
        self.returnOffset = returnOffset
        self.turnBlend = turnBlend

        let p = course.pathXZ.compactMap { $0.count >= 2 ? V(x: $0[0], z: $0[1]) : nil }
        var c: [Double] = [0]
        if p.count >= 2 {
            for i in 1..<p.count { c.append(c[i - 1] + hypot(p[i].x - p[i - 1].x, p[i].z - p[i - 1].z)) }
        }
        pts = p
        cum = c
        geoLength = c.last ?? 0

        // Tangenten je Stützpunkt
        var seg: [V] = []
        if p.count >= 2 {
            for i in 1..<p.count {
                let dx = p[i].x - p[i - 1].x, dz = p[i].z - p[i - 1].z
                let l = hypot(dx, dz)
                seg.append(l > 1e-9 ? V(x: dx / l, z: dz / l) : (seg.last ?? V(x: 0, z: -1)))
            }
        }
        var t: [V] = []
        if seg.isEmpty {
            t = p.map { _ in V(x: 0, z: -1) }
        } else {
            for i in 0..<p.count {
                let a = seg[max(i - 1, 0)], b = seg[min(i, seg.count - 1)]
                let sx = a.x + b.x, sz = a.z + b.z
                let l = hypot(sx, sz)
                t.append(l > 1e-9 ? V(x: sx / l, z: sz / l) : b)
            }
        }
        tangents = t

        let L = course.oneWayM > 0 ? course.oneWayM : geoLength
        oneWayLength = L
        hasTurn = course.turns > 0
        totalLength = hasTurn ? 2 * L : L

        // Wenderadius aus der gewünschten halben Wendelänge bestimmen
        let D = abs(returnOffset)
        func alpha(_ r: Double) -> Double { r > 0 ? acos(min(1, max(-1, (D / (2 * r) + 1) / 2))) : 0 }
        func half(_ r: Double) -> Double { r * (Double.pi + 4 * alpha(r)) / 2 }
        var r = D / 2
        if hasTurn, let fixed = course.turnRadiusM {
            r = max(fixed, r)
        } else if hasTurn, turnBlend > half(r) {
            var lo = r, hi = max(r, 1)
            while half(hi) < turnBlend { hi *= 2 }
            for _ in 0..<60 {
                let mid = (lo + hi) / 2
                if half(mid) < turnBlend { lo = mid } else { hi = mid }
            }
            r = (lo + hi) / 2
        }
        turnRadius = r
        turnAlpha = alpha(r)
        turnHalf = hasTurn ? min(max(half(r), Self.minTurnHalf), L) : 0
    }

    /// Wenden auf der Stelle statt Birnenkehre (Falk 29.11.2026: die Kehre mit kleinem Radius wirkte wie
    /// Schlangenlinien bzw. Kreisen). Gilt auf schmalen Strecken: Rückfahrt auf (fast) derselben Linie
    /// (`return_offset_m` unter 4 m, z. B. Grachten) und eine Birnenkehre wäre nötig. Breite Gewässer behalten die Kehre.
    public var usesSpotTurn: Bool { hasTurn && turnAlpha > 1e-6 && abs(returnOffset) < Self.spotTurnMaxOffset }
    public static let spotTurnMaxOffset = 4.0

    /// Wende auf der Stelle, u = 0…1 über die Wendelänge 2·half (Ruderdistanz). Lokales System am Wendebeginn:
    /// a entlang der Fahrtrichtung, l zur Rückfahrtseite, psi = Drehwinkel der Fahrtrichtung zur Rückfahrtseite.
    /// Das Boot gleitet aus (Geschwindigkeit stetig 1 → 0), dreht in der Mitte fast auf der Stelle um 180° und
    /// fährt auf der Rückfahrtlinie wieder an (0 → 1); Lage und Richtung sind an beiden Enden stetig.
    public static func spotTurn(u rawU: Double, half: Double, offset: Double) -> (a: Double, l: Double, psi: Double) {
        let u = min(max(rawU, 0), 1)
        let a = 2 * half * u * (1 - u)                 // da/dd = (1 − 2u) → 1 am Anfang, −1 am Ende
        let sm = u * u * (3 - 2 * u)
        let psi = Double.pi * u * u * u * (u * (6 * u - 15) + 10)   // smootherstep: Drehung ruhig an- und auslaufend
        return (a, offset * sm, psi)
    }

    /// halbe Wendelänge (m Ruderdistanz): Wende = [L − h, L + h]; 0 ohne Wende
    public var turnHalfLength: Double { turnHalf }
    /// Winkel α der Birnenkehre (rad): erster und letzter Bogen, aus Versatz und Radius
    public var turnAngle: Double { turnAlpha }

    // MARK: Geometrie

    /// Punkt und geglättete Tangente auf der Hinfahrtlinie bei Ruderdistanz s (0…L)
    private func sample(_ s: Double) -> (p: V, t: V) {
        guard pts.count >= 2, geoLength > 0, oneWayLength > 0 else {
            return (pts.first ?? V(x: 0, z: 0), V(x: 0, z: -1))
        }
        let g = min(max(s, 0), oneWayLength) * geoLength / oneWayLength
        var lo = 0, hi = cum.count - 1
        while hi - lo > 1 {
            let mid = (lo + hi) / 2
            if cum[mid] <= g { lo = mid } else { hi = mid }
        }
        let segLen = cum[hi] - cum[lo]
        let u = segLen > 0 ? (g - cum[lo]) / segLen : 0
        let a = pts[lo], b = pts[hi]
        let ta = tangents[lo], tb = tangents[hi]
        var tx = ta.x + (tb.x - ta.x) * u, tz = ta.z + (tb.z - ta.z) * u
        let l = hypot(tx, tz)
        if l > 1e-9 { tx /= l; tz /= l } else { tx = tb.x; tz = tb.z }
        return (V(x: a.x + (b.x - a.x) * u, z: a.z + (b.z - a.z) * u), V(x: tx, z: tz))
    }

    /// Normale zur Rückfahrtseite: links der Hinfahrt = rechts der Rückfahrt (x = Ost, z = −Nord)
    private func returnSide(_ t: V) -> V {
        let sign: Double = returnOffset < 0 ? -1 : 1
        return V(x: t.z * sign, z: -t.x * sign)
    }

    /// Position und Fahrtrichtung (Einheitsvektor) bei Distanz d, d bereits auf [0, total] begrenzt
    private func geometry(_ dd: Double) -> (p: V, dir: V) {
        let L = oneWayLength
        guard hasTurn else {
            let s = sample(dd)
            return (s.p, s.t)
        }
        let D = abs(returnOffset)
        if dd <= L - turnHalf || (turnHalf <= 0 && dd <= L) {
            let s = sample(dd)
            return (s.p, s.t)
        }
        if dd >= L + turnHalf {
            let s = sample(totalLength - dd)
            let n = returnSide(s.t)
            return (V(x: s.p.x + n.x * D, z: s.p.z + n.z * D), V(x: -s.t.x, z: -s.t.z))
        }
        // In der Wende: lokales Koordinatensystem am Wendebeginn (a entlang T0, l zur Rückfahrtseite)
        let s0 = sample(L - turnHalf)
        let n0 = returnSide(s0.t)
        let R = turnRadius, al = turnAlpha
        if usesSpotTurn {
            let k = Self.spotTurn(u: (dd - (L - turnHalf)) / (2 * turnHalf), half: turnHalf, offset: D)
            let p = V(x: s0.p.x + k.a * s0.t.x + k.l * n0.x, z: s0.p.z + k.a * s0.t.z + k.l * n0.z)
            let dir = V(x: cos(k.psi) * s0.t.x + sin(k.psi) * n0.x, z: cos(k.psi) * s0.t.z + sin(k.psi) * n0.z)
            return (p, dir)
        }
        let arcLen = R * (Double.pi + 4 * al)
        let q = (dd - (L - turnHalf)) / (2 * turnHalf) * arcLen
        let a: Double, l: Double, psi: Double
        if q <= R * al {
            // Bogen 1: kurz von der Rückfahrtseite weg
            let phi = q / R
            psi = -phi
            a = R * sin(phi); l = -R + R * cos(phi)
        } else if q <= R * (Double.pi + 3 * al) {
            // Bogen 2: grosse Kehre zur Rückfahrtseite
            psi = -al + (q - R * al) / R
            let cx = 2 * R * sin(al), cl = R * (2 * cos(al) - 1)
            a = cx + R * sin(psi); l = cl - R * cos(psi)
        } else {
            // Bogen 3: auf die Rückfahrtlinie einschwenken
            psi = Double.pi + al - (q - R * (Double.pi + 3 * al)) / R
            let cl = R * (4 * cos(al) - 1)
            a = -R * sin(psi); l = cl + R * cos(psi)
        }
        let p = V(x: s0.p.x + a * s0.t.x + l * n0.x, z: s0.p.z + a * s0.t.z + l * n0.z)
        let dir = V(x: cos(psi) * s0.t.x + sin(psi) * n0.x, z: cos(psi) * s0.t.z + sin(psi) * n0.z)
        return (p, dir)
    }

    private func clamp(_ d: Double) -> Double {
        guard d.isFinite else { return d == .infinity ? totalLength : 0 }
        return min(max(d, 0), totalLength)
    }

    /// Position ohne Richtung (Szenenkoordinaten x, z).
    public func position(atDistance d: Double) -> (x: Double, z: Double) {
        let g = geometry(clamp(d))
        return (g.p.x, g.p.z)
    }

    /// Lage auf der Hinfahrtlinie bei s (0 … L), ohne Wende (z. B. wenn das Training vor der Wende endet)
    public func outbound(atDistance s: Double) -> TrackPose {
        let g = sample(min(max(s.isFinite ? s : 0, 0), oneWayLength))
        let total = totalLength
        return TrackPose(x: g.p.x, z: g.p.z, heading: atan2(-g.t.x, -g.t.z), leg: 0,
                         progress: total > 0 ? s / total : 0, remaining: max(total - s, 0), finished: false)
    }

    public func pose(atDistance d: Double) -> TrackPose {
        let total = totalLength
        let dd = clamp(d)
        let g = geometry(dd)
        // heading 0 = Blick nach −z; Drehung um +y: Richtung (−sin h, −cos h)
        let heading = atan2(-g.dir.x, -g.dir.z)
        return TrackPose(x: g.p.x, z: g.p.z, heading: heading,
                         leg: (!hasTurn || dd <= oneWayLength) ? 0 : 1,
                         progress: total > 0 ? dd / total : 0, remaining: max(total - dd, 0),
                         finished: total > 0 && dd >= total)
    }
}
