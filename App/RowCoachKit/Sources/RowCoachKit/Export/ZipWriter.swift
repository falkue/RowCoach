import Foundation

// Kleiner ZIP-Schreiber für den Datenexport (docs/EXPORT.md). iOS hat keine ZIP-API; dieser Schreiber kommt mit
// Foundation aus und läuft auch unter Linux (Tests). Einträge werden mit Deflate gepackt, wo das Compression-Framework
// vorhanden ist (iOS, macOS: `NSData.compressed(using: .zlib)` liefert rohes DEFLATE nach RFC 1951, genau das, was
// ZIP erwartet); sonst und wenn Packen nichts bringt, unverändert gespeichert (Methode „store“). Kein ZIP64: höchstens
// 65 535 Einträge und 4 GiB je Datei und Archiv.

/// CRC-32 (IEEE 802.3, wie ZIP, PNG, gzip)
public struct CRC32: Sendable {
    private static let table: [UInt32] = (0..<256).map { i -> UInt32 in
        var c = UInt32(i)
        for _ in 0..<8 { c = (c & 1) != 0 ? 0xEDB8_8320 ^ (c >> 1) : c >> 1 }
        return c
    }

    public private(set) var value: UInt32 = 0
    private var state: UInt32 = 0xFFFF_FFFF

    public init() {}

    public mutating func update(_ data: Data) {
        var c = state
        Self.table.withUnsafeBufferPointer { t in
            data.withUnsafeBytes { (raw: UnsafeRawBufferPointer) in
                for b in raw { c = t[Int((c ^ UInt32(b)) & 0xFF)] ^ (c >> 8) }
            }
        }
        state = c
        value = c ^ 0xFFFF_FFFF
    }

    public static func checksum(_ data: Data) -> UInt32 {
        var c = CRC32()
        c.update(data)
        return c.value
    }
}

public enum ZipError: Error, Equatable {
    case tooManyEntries
    case entryTooLarge(String)
    case archiveTooLarge
    case duplicateName(String)
    case badName(String)
    case closed
}

/// Schreibt ein ZIP-Archiv Eintrag für Eintrag in eine Datei. Jeder Eintrag liegt kurz im Speicher (bzw. ist bei
/// `add(name:contentsOf:)` aus der Datei eingeblendet); das Archiv selbst wächst nur auf der Platte.
public final class ZipWriter {
    public enum Method: UInt16, Sendable {
        case store = 0
        case deflate = 8
    }

    /// true = Deflate verfügbar (Compression-Framework)
    public static var deflateAvailable: Bool {
        #if canImport(Compression)
        return true
        #else
        return false
        #endif
    }

    private struct Central {
        var name: Data
        var method: UInt16
        var crc: UInt32
        var compressedSize: UInt32
        var size: UInt32
        var offset: UInt32
    }

    private let handle: FileHandle
    private var entries: [Central] = []
    private var names: Set<String> = []
    private var offset: UInt64 = 0
    private let dosTime: UInt16
    private let dosDate: UInt16
    private let compress: Bool
    private var closed = false

    /// - Parameters:
    ///   - url: Zieldatei (wird überschrieben)
    ///   - date: Änderungsdatum aller Einträge (Ortszeit `timeZone`, wie ZIP es erwartet)
    ///   - compress: Deflate verwenden, wo verfügbar
    public init(url: URL, date: Date = Date(), timeZone: TimeZone = .current, compress: Bool = true) throws {
        _ = FileManager.default.createFile(atPath: url.path, contents: nil)
        handle = try FileHandle(forWritingTo: url)
        try handle.truncate(atOffset: 0)
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = timeZone
        let c = cal.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
        let year = max((c.year ?? 1980) - 1980, 0)
        dosDate = UInt16(truncatingIfNeeded: (year << 9) | ((c.month ?? 1) << 5) | (c.day ?? 1))
        dosTime = UInt16(truncatingIfNeeded: ((c.hour ?? 0) << 11) | ((c.minute ?? 0) << 5) | ((c.second ?? 0) / 2))
        self.compress = compress && Self.deflateAvailable
    }

    deinit {
        try? handle.close()
    }

    /// Eintrag aus dem Speicher; `name` mit „/“ als Trenner, ohne führenden „/“
    public func add(name: String, data: Data) throws {
        guard !closed else { throw ZipError.closed }
        guard !name.isEmpty, !name.hasPrefix("/"), !name.contains("\\"), !name.split(separator: "/").contains("..") else {
            throw ZipError.badName(name)
        }
        guard names.insert(name).inserted else { throw ZipError.duplicateName(name) }
        guard entries.count < 0xFFFF else { throw ZipError.tooManyEntries }
        guard data.count < 0xFFFF_FFFF else { throw ZipError.entryTooLarge(name) }

        let crc = CRC32.checksum(data)
        var method = Method.store
        var payload = data
        if compress, data.count > 64, let packed = Self.deflate(data), packed.count < data.count {
            method = .deflate
            payload = packed
        }
        let nameData = Data(name.utf8)
        guard offset + UInt64(30 + nameData.count + payload.count) < 0xFFFF_FFFF else { throw ZipError.archiveTooLarge }
        let entryOffset = UInt32(offset)

        var header = Data()
        header.appendLE(UInt32(0x0403_4B50))
        header.appendLE(UInt16(20))             // Version zum Entpacken: 2.0
        header.appendLE(UInt16(0x0800))         // Bit 11: Namen in UTF-8
        header.appendLE(method.rawValue)
        header.appendLE(dosTime)
        header.appendLE(dosDate)
        header.appendLE(crc)
        header.appendLE(UInt32(payload.count))
        header.appendLE(UInt32(data.count))
        header.appendLE(UInt16(nameData.count))
        header.appendLE(UInt16(0))              // kein Zusatzfeld
        header.append(nameData)
        try write(header)
        try write(payload)
        entries.append(Central(name: nameData, method: method.rawValue, crc: crc, compressedSize: UInt32(payload.count),
                               size: UInt32(data.count), offset: entryOffset))
    }

    /// Eintrag aus einer Datei (eingeblendet, nicht ganz in den Speicher gelesen)
    public func add(name: String, contentsOf url: URL) throws {
        let data = try Data(contentsOf: url, options: .alwaysMapped)
        try add(name: name, data: data)
    }

    /// Inhaltsverzeichnis und Abschluss schreiben, Datei schliessen
    public func finish() throws {
        guard !closed else { throw ZipError.closed }
        let cdOffset = offset
        var cd = Data()
        for e in entries {
            cd.appendLE(UInt32(0x0201_4B50))
            cd.appendLE(UInt16(20))             // erstellt mit: 2.0, MS-DOS-Attribute
            cd.appendLE(UInt16(20))
            cd.appendLE(UInt16(0x0800))
            cd.appendLE(e.method)
            cd.appendLE(dosTime)
            cd.appendLE(dosDate)
            cd.appendLE(e.crc)
            cd.appendLE(e.compressedSize)
            cd.appendLE(e.size)
            cd.appendLE(UInt16(e.name.count))
            cd.appendLE(UInt16(0))              // Zusatzfeld
            cd.appendLE(UInt16(0))              // Kommentar
            cd.appendLE(UInt16(0))              // Datenträger
            cd.appendLE(UInt16(0))              // interne Attribute
            cd.appendLE(UInt32(0))              // externe Attribute
            cd.appendLE(e.offset)
            cd.append(e.name)
        }
        guard cdOffset + UInt64(cd.count) < 0xFFFF_FFFF else { throw ZipError.archiveTooLarge }
        var end = Data()
        end.appendLE(UInt32(0x0605_4B50))
        end.appendLE(UInt16(0))
        end.appendLE(UInt16(0))
        end.appendLE(UInt16(entries.count))
        end.appendLE(UInt16(entries.count))
        end.appendLE(UInt32(cd.count))
        end.appendLE(UInt32(cdOffset))
        end.appendLE(UInt16(0))
        try write(cd)
        try write(end)
        try handle.close()
        closed = true
    }

    public var entryCount: Int { entries.count }

    private func write(_ data: Data) throws {
        try handle.write(contentsOf: data)
        offset += UInt64(data.count)
    }

    /// Rohes DEFLATE (RFC 1951) oder nil
    static func deflate(_ data: Data) -> Data? {
        #if canImport(Compression)
        return try? (data as NSData).compressed(using: .zlib) as Data
        #else
        return nil
        #endif
    }
}

extension Data {
    mutating func appendLE(_ v: UInt16) {
        append(UInt8(v & 0xFF))
        append(UInt8(v >> 8))
    }

    mutating func appendLE(_ v: UInt32) {
        append(UInt8(v & 0xFF))
        append(UInt8((v >> 8) & 0xFF))
        append(UInt8((v >> 16) & 0xFF))
        append(UInt8(v >> 24))
    }
}
