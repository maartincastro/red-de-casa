import Foundation

/// Lee la salida de `networkQuality -c`, la prueba de velocidad que trae macOS.
public enum LectorNetworkQuality {
    struct Salida: Decodable {
        let dl_throughput: Double
        let ul_throughput: Double
        let base_rtt: Double?
        let interface_name: String?
    }

    /// - Parameter interfazWiFi: la interfaz Wi-Fi del Mac (suele ser `en0`); cualquier otra se toma como cable.
    public static func leer(_ datos: Data, interfazWiFi: String = "en0", fecha: Date = Date()) throws -> MedicionVelocidad {
        let s = try JSONDecoder().decode(Salida.self, from: datos)
        return MedicionVelocidad(
            bajadaMbps: s.dl_throughput / 1_000_000,
            subidaMbps: s.ul_throughput / 1_000_000,
            latenciaMs: s.base_rtt,
            porCable: (s.interface_name.map { $0 != interfazWiFi }) ?? false,
            fecha: fecha
        )
    }
}

/// Lee la tabla ARP del Mac (`arp -an`): los aparatos con los que ha hablado hace poco.
/// Sirve con cualquier router, aunque no sepamos leer su panel.
public enum LectorARP {
    public static func leer(_ texto: String) -> [Aparato] {
        texto.split(separator: "\n").compactMap { linea in
            // ? (IP) at MAC on en0 ifscope [ethernet]
            let partes = linea.split(separator: " ").map(String.init)
            guard partes.count >= 4, partes[2] == "at" else { return nil }
            let ip = partes[1].trimmingCharacters(in: CharacterSet(charactersIn: "()"))
            let mac = completar(partes[3])
            guard mac.split(separator: ":").count == 6, !mac.hasPrefix("FF:FF"), !esMulticast(ip) else { return nil }
            return Aparato(mac: mac, ip: ip, nombreDeRed: nil, conexion: .desconocida)
        }
    }

    /// `arp` quita los ceros a la izquierda («0:1c:…»): los pone de vuelta.
    static func completar(_ mac: String) -> String {
        mac.split(separator: ":").map { $0.count == 1 ? "0\($0)" : String($0) }.joined(separator: ":").uppercased()
    }

    static func esMulticast(_ ip: String) -> Bool {
        guard let primero = Int(ip.split(separator: ".").first ?? "") else { return false }
        return (224...239).contains(primero) || ip.hasSuffix(".255")
    }
}
