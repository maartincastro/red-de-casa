import Foundation

/// Qué tipo de aparato parece, para poner un icono y un nombre que se entienda.
public enum TipoAparato: String, Sendable, CaseIterable {
    case movil, ordenador, tele, consola, camara, altavoz, router, bombilla, miniordenador, desconocido

    public var nombre: String {
        switch self {
        case .movil: "Móvil"
        case .ordenador: "Ordenador"
        case .tele: "Tele"
        case .consola: "Consola"
        case .camara: "Cámara"
        case .altavoz: "Altavoz o aparato de Amazon"
        case .router: "Router"
        case .bombilla: "Luz inteligente"
        case .miniordenador: "Miniordenador"
        case .desconocido: "Aparato"
        }
    }

    /// Nombre de símbolo SF Symbols para la interfaz.
    public var simbolo: String {
        switch self {
        case .movil: "iphone"
        case .ordenador: "laptopcomputer"
        case .tele: "tv"
        case .consola: "gamecontroller"
        case .camara: "web.camera"
        case .altavoz: "homepod"
        case .router: "wifi.router"
        case .bombilla: "lightbulb"
        case .miniordenador: "cpu"
        case .desconocido: "questionmark.circle"
        }
    }
}

public struct Identificacion: Equatable, Sendable {
    /// Fabricante según la dirección MAC, o `nil` si no se sabe.
    public let fabricante: String?
    public let tipo: TipoAparato
    /// Frase corta para la lista: «Cámara TP-Link», «PlayStation»…
    public let nombre: String
    /// La MAC es aleatoria (privada): los iPhone, Mac y Android modernos la cambian por red.
    public let macPrivada: Bool
}

/// Identifica aparatos a partir de su dirección MAC y del nombre que dan al router.
///
/// La tabla es pequeña a propósito: cada prefijo está comprobado contra el registro del IEEE.
/// Importar el registro completo es la issue «Fabricantes: registro IEEE sin conexión».
public enum Fabricantes {
    /// Prefijo (3 primeros bytes, en mayúsculas con «:») → fabricante.
    static let tabla: [String: String] = [
        "98:03:8E": "TP-Link",
        "94:3A:91": "Amazon",
        "F8:FC:E1": "Amazon",
        "40:1C:83": "Intel",
        "D4:5E:EC": "Xiaomi",
        "C8:4A:A0": "Sony Interactive Entertainment",
        "C4:27:28": "ZTE",
        "3C:22:FB": "Apple",
        "00:17:88": "Philips",
        "B8:27:EB": "Raspberry Pi",
    ]

    public static func normalizar(_ mac: String) -> String {
        mac.uppercased().replacingOccurrences(of: "-", with: ":")
    }

    /// Una MAC «administrada localmente» (segundo bit del primer byte a 1) no es de fábrica:
    /// la ha inventado el propio aparato para no ser rastreado.
    public static func esPrivada(_ mac: String) -> Bool {
        let m = normalizar(mac)
        guard let primero = UInt8(m.prefix(2), radix: 16) else { return false }
        return primero & 0b10 != 0
    }

    public static func fabricante(de mac: String) -> String? {
        tabla[String(normalizar(mac).prefix(8))]
    }

    public static func identificar(mac: String, nombreDeRed: String?, conexion: Conexion = .desconocida) -> Identificacion {
        let privada = esPrivada(mac)
        let fabricante = privada ? nil : fabricante(de: mac)
        let nombreRed = (nombreDeRed ?? "").lowercased()
        let tipo = tipoProbable(fabricante: fabricante, nombreDeRed: nombreRed)
        return Identificacion(
            fabricante: fabricante,
            tipo: tipo,
            nombre: nombreLegible(tipo: tipo, fabricante: fabricante, privada: privada, nombreDeRed: nombreDeRed),
            macPrivada: privada
        )
    }

    static func tipoProbable(fabricante: String?, nombreDeRed n: String) -> TipoAparato {
        // El nombre que el aparato da al router manda: es más concreto que el fabricante.
        if n.contains("iphone") || n.contains("android") || n.contains("galaxy") || n.contains("pixel") { return .movil }
        if n.contains("ipad") || n.contains("macbook") || n.contains("imac") || n.contains("laptop") || n.contains("desktop") { return .ordenador }
        if n.contains("tv") || n.contains("bravia") || n.contains("chromecast") { return .tele }
        if n.contains("tapo") || n.hasPrefix("c200") || n.contains("cam") { return .camara }
        if n.contains("echo") || n.contains("alexa") { return .altavoz }
        if n.contains("playstation") || n.hasPrefix("ps4") || n.hasPrefix("ps5") || n.contains("xbox") || n.contains("switch") { return .consola }

        switch fabricante {
        case "Sony Interactive Entertainment": return .consola
        case "Amazon": return .altavoz
        case "Intel": return .ordenador
        case "ZTE": return .router
        case "Philips": return .bombilla
        case "Raspberry Pi": return .miniordenador
        default: return .desconocido
        }
    }

    static func nombreLegible(tipo: TipoAparato, fabricante: String?, privada: Bool, nombreDeRed: String?) -> String {
        switch (tipo, fabricante) {
        case (.consola, "Sony Interactive Entertainment"): return "PlayStation"
        case (.altavoz, "Amazon"): return "Aparato de Amazon (Echo, Fire TV…)"
        case (.ordenador, "Intel"): return "Ordenador (tarjeta Intel)"
        case (.desconocido, let f?): return "Aparato \(f)"
        case (.desconocido, nil) where privada: return "Aparato con dirección privada"
        case (.desconocido, nil): return nombreDeRed ?? "Aparato sin identificar"
        case (let t, let f?): return "\(t.nombre) \(f)"
        case (let t, nil): return t.nombre
        }
    }
}
