import Foundation
@testable import RedKit

enum Fixture {
    static func datos(_ nombre: String) throws -> Data {
        guard let url = Bundle.module.url(forResource: nombre, withExtension: nil, subdirectory: "Fixtures") else {
            throw CocoaError(.fileNoSuchFile, userInfo: [NSFilePathErrorKey: nombre])
        }
        return try Data(contentsOf: url)
    }

    static func zte(_ nombre: String) throws -> RespuestaZTE {
        try LectorXMLZTE.leer(try datos("zte-h3600/\(nombre).xml"))
    }

    static func texto(_ nombre: String) throws -> String {
        String(decoding: try datos(nombre), as: UTF8.self)
    }
}

func medicion(_ bajada: Double, cable: Bool = false) -> MedicionVelocidad {
    MedicionVelocidad(bajadaMbps: bajada, subidaMbps: bajada / 2, latenciaMs: 20, porCable: cable, fecha: Date(timeIntervalSince1970: 0))
}

func wifi(_ dBm: Int, banda: Banda = .ghz5) -> EstadoWiFi {
    EstadoWiFi(senalDBm: dBm, ruidoDBm: -95, canal: 36, anchoMHz: 80, banda: banda, velocidadEnlaceMbps: 600)
}
