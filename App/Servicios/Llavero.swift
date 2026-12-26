import Foundation
import Security

/// Guarda la contraseña del router en el llavero del Mac. Nunca en archivos ni en ajustes.
enum Llavero {
    static let servicio = "dev.mrtin.red-de-casa.router"

    static func guardar(_ contrasena: String, cuenta: String) {
        let consulta: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: servicio, kSecAttrAccount as String: cuenta]
        SecItemDelete(consulta as CFDictionary)
        var nuevo = consulta
        nuevo[kSecValueData as String] = Data(contrasena.utf8)
        SecItemAdd(nuevo as CFDictionary, nil)
    }

    static func leer(cuenta: String) -> String? {
        let consulta: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: servicio,
            kSecAttrAccount as String: cuenta, kSecReturnData as String: true, kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var resultado: AnyObject?
        guard SecItemCopyMatching(consulta as CFDictionary, &resultado) == errSecSuccess, let datos = resultado as? Data else { return nil }
        return String(decoding: datos, as: UTF8.self)
    }

    static func borrar(cuenta: String) {
        let consulta: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: servicio, kSecAttrAccount as String: cuenta]
        SecItemDelete(consulta as CFDictionary)
    }
}
