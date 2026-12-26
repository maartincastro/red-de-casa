import Foundation

/// Lo grave que es algo, en semáforo. El orden importa: `.problema` es lo peor.
public enum Nivel: Int, Comparable, Sendable, Codable {
    case bien = 0
    case atencion = 1
    case problema = 2

    public static func < (a: Nivel, b: Nivel) -> Bool { a.rawValue < b.rawValue }

    public var nombre: String {
        switch self {
        case .bien: "Todo bien"
        case .atencion: "Ojo"
        case .problema: "Problema"
        }
    }
}

/// Una conclusión explicada para cualquiera: una frase y el porqué.
public struct Veredicto: Equatable, Sendable, Identifiable {
    public var id: String { titulo }
    public let nivel: Nivel
    public let titulo: String
    public let explicacion: String
    /// Qué puede hacer la persona, si hay algo que hacer.
    public let consejo: String?

    public init(nivel: Nivel, titulo: String, explicacion: String, consejo: String? = nil) {
        self.nivel = nivel
        self.titulo = titulo
        self.explicacion = explicacion
        self.consejo = consejo
    }
}

public enum Banda: String, Sendable, Codable, CaseIterable {
    case ghz24 = "2,4 GHz"
    case ghz5 = "5 GHz"
    case ghz6 = "6 GHz"
}

public enum Conexion: Equatable, Sendable {
    case wifi(Banda?)
    case cable(puerto: String?)
    case desconocida

    public var descripcion: String {
        switch self {
        case .wifi(let banda?): "Wi-Fi \(banda.rawValue)"
        case .wifi(nil): "Wi-Fi"
        case .cable: "Cable"
        case .desconocida: "—"
        }
    }
}

/// Un aparato conectado a la red, tal y como lo cuenta el router o la tabla ARP del Mac.
public struct Aparato: Equatable, Sendable, Identifiable {
    public var id: String { mac.uppercased() }
    public let mac: String
    public let ip: String?
    /// El nombre que el aparato le da al router (puede venir vacío).
    public let nombreDeRed: String?
    public let conexion: Conexion

    public init(mac: String, ip: String?, nombreDeRed: String?, conexion: Conexion) {
        self.mac = mac
        self.ip = ip
        let limpio = nombreDeRed?.trimmingCharacters(in: .whitespacesAndNewlines)
        self.nombreDeRed = (limpio?.isEmpty ?? true) ? nil : limpio
        self.conexion = conexion
    }
}

/// Lo que el Mac sabe de su conexión Wi-Fi ahora mismo.
public struct EstadoWiFi: Equatable, Sendable {
    /// Intensidad de la señal en dBm (−30 es pegado al router, −80 es casi sin señal).
    public let senalDBm: Int
    public let ruidoDBm: Int
    public let canal: Int
    public let anchoMHz: Int
    public let banda: Banda
    /// Velocidad a la que el Mac envía al router en este instante (cambia cada segundo).
    public let velocidadEnlaceMbps: Double?

    public init(senalDBm: Int, ruidoDBm: Int, canal: Int, anchoMHz: Int, banda: Banda, velocidadEnlaceMbps: Double?) {
        self.senalDBm = senalDBm
        self.ruidoDBm = ruidoDBm
        self.canal = canal
        self.anchoMHz = anchoMHz
        self.banda = banda
        self.velocidadEnlaceMbps = velocidadEnlaceMbps
    }
}

public struct MedicionVelocidad: Equatable, Sendable, Codable {
    public let bajadaMbps: Double
    public let subidaMbps: Double
    /// Latencia en reposo, en milisegundos.
    public let latenciaMs: Double?
    public let porCable: Bool
    public let fecha: Date

    public init(bajadaMbps: Double, subidaMbps: Double, latenciaMs: Double?, porCable: Bool, fecha: Date) {
        self.bajadaMbps = bajadaMbps
        self.subidaMbps = subidaMbps
        self.latenciaMs = latenciaMs
        self.porCable = porCable
        self.fecha = fecha
    }
}

public enum Cifrado: Equatable, Sendable {
    case abierta
    case wep
    /// WPA o WPA2 con TKIP: antiguo y roto.
    case wpaTKIP
    case wpa2
    case wpa2wpa3
    case wpa3
    case desconocido(String)
}

public struct RedWiFi: Equatable, Sendable {
    public let alias: String
    public let banda: Banda?
    public let activa: Bool
    public let cifrado: Cifrado

    public init(alias: String, banda: Banda?, activa: Bool, cifrado: Cifrado) {
        self.alias = alias
        self.banda = banda
        self.activa = activa
        self.cifrado = cifrado
    }
}

public enum NivelFirewall: Equatable, Sendable {
    case alto, medio, bajo, apagado, desconocido
}

/// Ajustes del router que importan para la seguridad.
public struct ConfiguracionRouter: Equatable, Sendable {
    public let upnpActivo: Bool
    public let dmzActiva: Bool
    public let puertosReenviados: Int
    public let firewall: NivelFirewall
    public let redes: [RedWiFi]
    /// Velocidad del cable entre el router y la fibra, en Mb/s.
    public let enlaceFibraMbps: Int?

    public init(upnpActivo: Bool, dmzActiva: Bool, puertosReenviados: Int, firewall: NivelFirewall, redes: [RedWiFi], enlaceFibraMbps: Int?) {
        self.upnpActivo = upnpActivo
        self.dmzActiva = dmzActiva
        self.puertosReenviados = puertosReenviados
        self.firewall = firewall
        self.redes = redes
        self.enlaceFibraMbps = enlaceFibraMbps
    }
}
