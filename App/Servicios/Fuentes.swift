import CoreWLAN
import Foundation
import RedKit

/// De dónde saca la app los datos. La demo y el Mac real cumplen lo mismo, así la interfaz
/// y los tests de punta a punta no dependen de la red de quien los ejecuta.
protocol FuenteDatos: Sendable {
    func wifi() async -> EstadoWiFi?
    func aparatos(router: CredencialesRouter?) async throws -> [Aparato]
    func configuracionRouter(_ credenciales: CredencialesRouter) async throws -> ConfiguracionRouter
    func medirVelocidad() async throws -> MedicionVelocidad
}

struct CredencialesRouter: Sendable {
    let direccion: URL
    let usuario: String
    let contrasena: String
}

struct FuenteDemo: FuenteDatos {
    func wifi() async -> EstadoWiFi? { Demo.wifi }
    func aparatos(router: CredencialesRouter?) async throws -> [Aparato] { Demo.aparatos }
    func configuracionRouter(_ credenciales: CredencialesRouter) async throws -> ConfiguracionRouter { Demo.router }
    func medirVelocidad() async throws -> MedicionVelocidad {
        // En el recorrido del vídeo tarda más, para que se vea el velocímetro girando.
        try await Task.sleep(for: .milliseconds(Recorrido.activo ? 2600 : 400))
        return Demo.velocidad
    }
}

struct FuenteMac: FuenteDatos {
    func wifi() async -> EstadoWiFi? {
        guard let i = CWWiFiClient.shared().interface(), i.powerOn(), let canal = i.wlanChannel(), i.rssiValue() != 0 else { return nil }
        let banda: Banda = switch canal.channelBand {
        case .band2GHz: .ghz24
        case .band6GHz: .ghz6
        default: .ghz5
        }
        let ancho = switch canal.channelWidth {
        case .width20MHz: 20
        case .width40MHz: 40
        case .width80MHz: 80
        case .width160MHz: 160
        default: 0
        }
        let enlace = i.transmitRate()
        return EstadoWiFi(senalDBm: i.rssiValue(), ruidoDBm: i.noiseMeasurement(), canal: canal.channelNumber,
                          anchoMHz: ancho, banda: banda, velocidadEnlaceMbps: enlace > 0 ? enlace : nil)
    }

    func aparatos(router: CredencialesRouter?) async throws -> [Aparato] {
        if let router {
            let cliente = ClienteZTEH3600(base: router.direccion)
            try await cliente.iniciarSesion(usuario: router.usuario, contrasena: router.contrasena)
            return try await cliente.aparatos()
        }
        // Sin router: lo que el Mac ha visto en la red hace poco.
        let salida = try await Proceso.ejecutar("/usr/sbin/arp", ["-an"])
        return LectorARP.leer(salida)
    }

    func configuracionRouter(_ credenciales: CredencialesRouter) async throws -> ConfiguracionRouter {
        let cliente = ClienteZTEH3600(base: credenciales.direccion)
        try await cliente.iniciarSesion(usuario: credenciales.usuario, contrasena: credenciales.contrasena)
        return try await cliente.configuracion()
    }

    func medirVelocidad() async throws -> MedicionVelocidad {
        let wifi = CWWiFiClient.shared().interface()?.interfaceName ?? "en0"
        let salida = try await Proceso.ejecutar("/usr/bin/networkQuality", ["-c"])
        return try LectorNetworkQuality.leer(Data(salida.utf8), interfazWiFi: wifi)
    }
}

enum Proceso {
    struct Fallo: LocalizedError {
        let comando: String
        var errorDescription: String? { "No se pudo ejecutar \(comando)" }
    }

    static func ejecutar(_ ruta: String, _ argumentos: [String]) async throws -> String {
        try await withCheckedThrowingContinuation { continuacion in
            let p = Process()
            p.executableURL = URL(fileURLWithPath: ruta)
            p.arguments = argumentos
            let tubo = Pipe()
            p.standardOutput = tubo
            p.standardError = Pipe()
            p.terminationHandler = { proceso in
                let datos = tubo.fileHandleForReading.readDataToEndOfFile()
                if proceso.terminationStatus == 0 {
                    continuacion.resume(returning: String(decoding: datos, as: UTF8.self))
                } else {
                    continuacion.resume(throwing: Fallo(comando: ruta))
                }
            }
            do { try p.run() } catch { continuacion.resume(throwing: error) }
        }
    }
}
