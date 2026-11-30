import Foundation
import OSLog
import QuartzCore
import RealityKit
import simd
import UIKit

/// Nessie auf Loch Ness (Falk, 30.11.2026: „bei Loch Ness hin und wieder noch Nessie, das Seemonster, erscheinen
/// lassen“). Aktiv nur auf Strecken mit `"creatures": ["nessie"]` in course.json.
///
/// Ablauf: Nach einigen Minuten Rudern taucht Nessie (≈ 16 m lang) 70–85 m voraus und 14–20 m seitlich auf (4 s),
/// schwimmt langsam in Fahrtrichtung mit (11 s, Hals und Kopf wiegen sich, Buckel schaukeln, Ringe im Wasser), sodass
/// das Boot aufholt, und taucht noch im Bild wieder ab (5 s). Danach Pause von 3–6 Minuten. Erstes Auftauchen nach 75–120 s Rudern.
/// Testbetrieb: `-demoNessie 1` – erstes Auftauchen nach 8 s, danach alle 40 s.
///
/// Robust wie `TrafficSystem` (A12X): Das Modell entsteht beim Einschalten vor dem Laden der Landschaft, bleibt immer
/// aktiv und parkt unbenutzt 400 m unter dem Boot; Auf- und Abtauchen über die Höhe, nicht über Transparenz.
/// Koordinaten wie `BoatRig`: Ursprung auf der Wasserlinie, vorne = −z, y = oben.
@MainActor
final class NessieSystem {
    let root = Entity()
    private static let log = Logger(subsystem: "com.falkue.RowCoach", category: "Scene")
    private static let parkDepth: Float = 400

    private var model: Entity?
    private var neck = Entity()
    private var humps: [(entity: Entity, baseY: Float, phase: Float)] = []
    private var rings: [ModelEntity] = []

    private enum Phase { case waiting, rising, swimming, diving }
    private var phase = Phase.waiting
    private var phaseTime = 0.0
    /// Ruderzeit bis zum nächsten Auftauchen (s); zählt nur, solange das Boot fährt
    private var countdown = 0.0
    private var position = SIMD2<Double>(0, 0)
    private var heading = 0.0
    private var lastBoat: SIMD2<Double>?
    private var clock = 0.0
    private let demo = UserDefaults.standard.bool(forKey: "demoNessie")

    private static let riseDuration = 4.0
    private static let swimDuration = 11.0
    private static let diveDuration = 5.0
    private static let swimSpeed = 1.1
    /// Massstab des Modells (Grundmodell ≈ 9 m lang, Hals 3,4 m hoch)
    private static let scale: Float = 1.8

    init() {
        root.name = "creatures"
    }

    /// Wesen der Strecke (course.json `creatures`); bisher nur "nessie"
    var enabled = false {
        didSet {
            guard enabled != oldValue else { return }
            if enabled, model == nil { build() }
            phase = .waiting
            countdown = demo ? 8 : Double.random(in: 75...120)
            park(near: lastBoat ?? .zero)
            Self.log.notice("Nessie \(self.enabled ? "an" : "aus", privacy: .public)")
        }
    }

    // MARK: - Pro Bild

    func step(dt: Double, boatX: Double, boatZ: Double, heading boatHeading: Double) {
        guard enabled, model != nil else { return }
        clock += dt
        let boat = SIMD2(boatX, boatZ)
        let moved = lastBoat.map { simd_distance($0, boat) } ?? 0
        lastBoat = boat
        // Sprung = neue Fahrt oder Wende auf der Stelle: zurück in die Warteschleife
        if moved > 60 {
            phase = .waiting
            park(near: boat)
            return
        }
        switch phase {
        case .waiting:
            park(near: boat)
            if moved / max(dt, 1e-3) > 0.8 { countdown -= dt }   // nur beim Rudern
            if countdown <= 0 { surface(boat: boat, boatHeading: boatHeading) }
            return
        case .rising:
            if phaseTime >= Self.riseDuration { phase = .swimming; phaseTime = 0 }
        case .swimming:
            if phaseTime >= Self.swimDuration { phase = .diving; phaseTime = 0 }
        case .diving:
            if phaseTime >= Self.diveDuration {
                phase = .waiting
                countdown = demo ? 40 : Double.random(in: 180...360)
                park(near: boat)
                return
            }
        }
        phaseTime += dt
        // Vorwärts schwimmen (Richtung wie beim Boot: vorne = (−sin h, −cos h))
        position += SIMD2(-sin(heading), -cos(heading)) * Self.swimSpeed * dt
        pose()
    }

    private func surface(boat: SIMD2<Double>, boatHeading: Double) {
        let forward = SIMD2(-sin(boatHeading), -cos(boatHeading))
        let right = SIMD2(-forward.y, forward.x)
        let side: Double = Bool.random() ? 1 : -1
        let ahead = Double.random(in: 70...85), lateral = Double.random(in: 14...20)
        position = boat + forward * ahead + right * side * lateral
        // in Fahrtrichtung des Ruderers, leicht nach aussen: bleibt länger im Bild (Kamera schaut nach vorn) und
        // taucht noch sichtbar vor dem Boot ab (Mac-Test 30.11.: entgegenkommend war sie nach 10 s aus dem Bild)
        heading = boatHeading + side * 0.10
        phase = .rising
        phaseTime = 0
        Self.log.notice("Nessie taucht auf: \(Int(ahead)) m voraus, \(Int(lateral)) m \(side > 0 ? "rechts" : "links", privacy: .public)")
    }

    /// Lage und Bewegung je Bild
    private func pose() {
        guard let model else { return }
        let t = Float(clock)
        let p = Float(phaseTime)
        var y: Float = 0
        var pitch: Float = 0
        switch phase {
        case .rising:
            let k = smooth(p / Float(Self.riseDuration))
            y = -9 * (1 - k)
            pitch = 0.18 * (1 - k)          // Kopf voraus aus dem Wasser
        case .diving:
            let k = smooth(p / Float(Self.diveDuration))
            y = -11 * k
            pitch = -0.22 * k               // Kopf voraus ins Wasser
        default:
            break
        }
        model.position = [Float(position.x), y + 0.06 * sin(t * 1.3), Float(position.y)]
        model.orientation = simd_quatf(angle: Float(heading), axis: [0, 1, 0]) * simd_quatf(angle: pitch, axis: [1, 0, 0])
        // Hals wiegt sich, Kopf schaut sich um
        neck.orientation = simd_quatf(angle: 0.28 * sin(t * 0.55), axis: [0, 1, 0])
            * simd_quatf(angle: 0.07 * sin(t * 0.9 + 0.6), axis: [1, 0, 0])
        for h in humps {
            h.entity.position.y = h.baseY + 0.12 * sin(t * 1.4 + h.phase)
        }
        // Ringe: wachsen über 3 s von 1 auf 4 m, dann von vorne
        for (i, ring) in rings.enumerated() {
            let k = ((t / 3) + Float(i) * 0.5).truncatingRemainder(dividingBy: 1)
            let s = 1.5 + 3.5 * k
            ring.scale = [s, 1, s]
            ring.position.y = (0.03 - y) / Self.scale   // bleibt auf der Wasserfläche, auch beim Auf-/Abtauchen
        }
    }

    private func park(near boat: SIMD2<Double>) {
        model?.position = [Float(boat.x), -Self.parkDepth, Float(boat.y)]
    }

    private func smooth(_ x: Float) -> Float {
        let c = min(max(x, 0), 1)
        return c * c * (3 - 2 * c)
    }

    // MARK: - Modell

    private func build() {
        let body = SimpleMaterial(color: UIColor(red: 0.20, green: 0.40, blue: 0.29, alpha: 1), roughness: 0.8, isMetallic: false)
        let belly = SimpleMaterial(color: UIColor(red: 0.55, green: 0.62, blue: 0.40, alpha: 1), roughness: 0.9, isMetallic: false)
        let black = SimpleMaterial(color: UIColor(white: 0.04, alpha: 1), roughness: 0.15, isMetallic: false)
        let white = SimpleMaterial(color: UIColor(white: 0.97, alpha: 1), roughness: 0.3, isMetallic: false)
        let sphere = MeshResource.generateSphere(radius: 1)

        func blob(_ m: SimpleMaterial, _ center: SIMD3<Float>, _ scale: SIMD3<Float>, parent: Entity) -> ModelEntity {
            let e = ModelEntity(mesh: sphere, materials: [m])
            e.position = center
            e.scale = scale
            e.components.set(DynamicLightShadowComponent(castsShadow: false))
            parent.addChild(e)
            return e
        }

        let m = Entity()
        m.name = "nessie"
        // Buckel und Schwanzspitze (halb im Wasser)
        humps = []
        let humpSpecs: [(SIMD3<Float>, SIMD3<Float>)] = [
            ([0, -0.25, 0.0], [1.15, 0.95, 1.7]),
            ([0, -0.30, 3.4], [0.95, 0.80, 1.35]),
            ([0, -0.30, 6.2], [0.65, 0.55, 1.05]),
            ([0, 0.05, 8.3], [0.28, 0.32, 0.75]),
        ]
        for (i, spec) in humpSpecs.enumerated() {
            let e = blob(body, spec.0, spec.1, parent: m)
            humps.append((entity: e as Entity, baseY: spec.0.y, phase: Float(i) * 1.1))
        }
        // Hals als Kette aus Kugeln, Gelenk am vorderen Buckel
        let n = Entity()
        n.position = [0, 0, -1.2]
        m.addChild(n)
        let steps = 12
        for i in 0...steps {
            let s = Float(i) / Float(steps)
            let y = 3.4 * sin(s * .pi / 2) - 0.2
            let z = -1.6 * s - 0.9 * s * s
            let r = 0.62 - 0.30 * s
            _ = blob(body, [0, y, z], [r, r, r], parent: n)
            if i % 3 == 1 { _ = blob(belly, [0, y - 0.05, z - r * 0.55], [r * 0.7, r * 0.8, r * 0.5], parent: n) }
        }
        // Kopf: länglich, mit Augen, Glanzpunkten, Nüstern und zwei kleinen Hörnchen
        let headCenter = SIMD3<Float>(0, 3.35, -3.05)
        _ = blob(body, headCenter, [0.52, 0.44, 0.84], parent: n)
        _ = blob(belly, headCenter + [0, -0.12, -0.32], [0.30, 0.18, 0.40], parent: n)
        for x: Float in [-0.24, 0.24] {
            _ = blob(white, headCenter + [x, 0.14, -0.18], [0.11, 0.11, 0.11], parent: n)
            _ = blob(black, headCenter + [x * 1.12, 0.15, -0.24], [0.065, 0.065, 0.065], parent: n)
            _ = blob(body, headCenter + [x * 0.5, 0.32, 0.18], [0.07, 0.14, 0.07], parent: n)
            _ = blob(black, headCenter + [x * 0.35, 0.05, -0.64], [0.035, 0.035, 0.035], parent: n)
        }
        neck = n
        // Ringe im Wasser (unbeleuchtet, halbdurchsichtig, wie das Kielwasser der Schiffe)
        rings = []
        var ringMaterial = UnlitMaterial()
        ringMaterial.color = .init(tint: UIColor(red: 0.92, green: 0.96, blue: 1.0, alpha: 1))
        ringMaterial.blending = .transparent(opacity: .init(floatLiteral: 0.28))
        ringMaterial.faceCulling = .none
        ringMaterial.writesDepth = false
        if let ringMesh = Self.ringMesh() {
            for center: SIMD3<Float> in [[0, 0, -1.2], [0, 0, 3.4]] {
                for _ in 0..<2 {
                    let r = ModelEntity(mesh: ringMesh, materials: [ringMaterial])
                    r.position = center
                    r.components.set(DynamicLightShadowComponent(castsShadow: false))
                    m.addChild(r)
                    rings.append(r)
                }
            }
        }
        // gross genug, dass sie auf dem iPhone aus 70 m auffällt (Mac-Test 30.11.: bei 1:1 nur 20–30 px hoch)
        m.scale = [Self.scale, Self.scale, Self.scale]
        root.addChild(m)
        model = m
    }

    /// flacher Ring (Innenradius 0,85, aussen 1), in der Wasserebene
    private static func ringMesh() -> MeshResource? {
        let segments = 48
        var positions: [SIMD3<Float>] = []
        var normals: [SIMD3<Float>] = []
        var indices: [UInt32] = []
        for i in 0...segments {
            let a = Float(i) / Float(segments) * 2 * .pi
            positions.append([0.85 * cos(a), 0, 0.85 * sin(a)])
            positions.append([cos(a), 0, sin(a)])
            normals += [[0, 1, 0], [0, 1, 0]]
        }
        for i in 0..<segments {
            let b = UInt32(i * 2)
            indices += [b, b + 1, b + 2, b + 1, b + 3, b + 2]
        }
        var d = MeshDescriptor(name: "nessie-ring")
        d.positions = MeshBuffers.Positions(positions)
        d.normals = MeshBuffers.Normals(normals)
        d.primitives = .triangles(indices)
        return try? MeshResource.generate(from: [d])
    }
}
