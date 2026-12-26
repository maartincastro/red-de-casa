import CryptoKit
import Foundation

/// Lee el panel del router ZTE ZXHN H3600 (el que da Digi en España).
///
/// Comprobado contra un H3600 V9 con firmware `V9.0.0P4_DIGI` (diciembre de 2026). Lo marcado
/// «sin comprobar» se ha deducido del panel pero no se ha visto en un router real.
public enum ZTEH3600 {
    /// Cada dato se pide en dos pasos: primero la «vista» (si no, el router responde SessionTimeout)
    /// y luego los datos.
    public struct Pagina: Sendable, Equatable {
        public let vista: String
        public let datos: String

        public static let aparatosWiFi = Pagina(vista: "localNetStatus", datos: "accessdev_ssiddev_lua.lua")
        public static let aparatosCable = Pagina(vista: "localNetStatus", datos: "accessdev_landevs_lua.lua")
        public static let redesWiFi = Pagina(vista: "localNetStatus", datos: "wlan_status_lua.lua")
        public static let ajustesWiFi = Pagina(vista: "wlanBasic", datos: "wlan_basicadconf_lua.lua")
        public static let upnp = Pagina(vista: "upnp", datos: "upnp_upnp_m.lua")
        public static let firewall = Pagina(vista: "firewall", datos: "firewall_config_lua.lua")
        public static let dmz = Pagina(vista: "dmzMenu", datos: "firewall_dmz_m.lua")
        public static let reenvioPuertos = Pagina(vista: "portForwardingMenu", datos: "firewall_portforwarding_m.lua")
        public static let fibra = Pagina(vista: "ethWanStatus", datos: "eth_interface_status_lua.lua")
    }

    // MARK: - Interpretación

    static func banda(deAlias alias: String) -> Banda? {
        // SSID1–4 son 2,4 GHz y SSID5–8 son 5 GHz.
        guard let n = Int(alias.filter(\.isNumber)) else { return nil }
        return n <= 4 ? .ghz24 : .ghz5
    }

    public static func aparatos(wifi: RespuestaZTE, cable: RespuestaZTE) -> [Aparato] {
        let porWiFi = wifi.instancias("OBJ_ACCESSDEV_ID").map { i in
            Aparato(mac: i["MACAddress"] ?? "", ip: i["IPAddress"], nombreDeRed: i["HostName"], conexion: .wifi(banda(deAlias: i["AliasName"] ?? "")))
        }
        let porCable = cable.instancias("OBJ_ACCESSDEV_ID").map { i in
            Aparato(mac: i["MACAddress"] ?? "", ip: i["IPAddress"], nombreDeRed: i["HostName"], conexion: .cable(puerto: i["AliasName"]))
        }
        return (porWiFi + porCable).filter { !$0.mac.isEmpty }
    }

    static func cifrado(_ i: [String: String]) -> Cifrado {
        let tipo = i["BeaconType"] ?? ""
        let autenticacion = i["11iAuthMode"] ?? ""
        let encriptado = i["11iEncryptType"] ?? i["WPAEncryptType"] ?? ""
        switch tipo {
        case "None": return .abierta // sin comprobar
        case "Basic": return .wep // sin comprobar
        case "WPAand11i", "WPA": return .wpaTKIP // sin comprobar
        case "11i":
            if autenticacion.contains("SAE") { return autenticacion.contains("PSK") ? .wpa2wpa3 : .wpa3 } // sin comprobar
            if encriptado.contains("TKIP") { return .wpaTKIP } // sin comprobar
            return .wpa2 // comprobado: PSKAuthentication + AESEncryption
        case let t where t.contains("WPA3") || t.contains("SAE"):
            return .wpa3 // sin comprobar
        default:
            return .desconocido([tipo, autenticacion, encriptado].filter { !$0.isEmpty }.joined(separator: " / "))
        }
    }

    public static func redes(_ r: RespuestaZTE) -> [RedWiFi] {
        r.instancias("OBJ_WLANAP_ID").map { i in
            let vista = i["WLANViewName"] ?? ""
            let banda: Banda? = vista.hasSuffix("RD1") ? .ghz24 : vista.hasSuffix("RD2") ? .ghz5 : banda(deAlias: i["Alias"] ?? "")
            return RedWiFi(alias: i["Alias"] ?? "", banda: banda, activa: i["Enable"] == "1", cifrado: cifrado(i))
        }
    }

    static func firewall(_ r: RespuestaZTE) -> NivelFirewall {
        switch r.instancias("OBJ_FWLEVEL_ID").first?["Level"] {
        case "Middle": .medio // comprobado
        case "High": .alto // sin comprobar
        case "Low": .bajo // sin comprobar
        case "Off", "Disable": .apagado // sin comprobar
        default: .desconocido
        }
    }

    public static func configuracion(
        redes: RespuestaZTE, upnp: RespuestaZTE, firewall fw: RespuestaZTE,
        dmz: RespuestaZTE, reenvios: RespuestaZTE, fibra: RespuestaZTE
    ) -> ConfiguracionRouter {
        ConfiguracionRouter(
            upnpActivo: upnp.instancias("OBJ_UPNPCONFIG_ID").first?["OBJ_UPNPCONFIG_ID.EnableUPnPIGD"] == "1",
            dmzActiva: dmz.instancias("OBJ_FWDMZ_ID").first?["OBJ_FWDMZ_ID.Enable"] == "1",
            puertosReenviados: reenvios.instancias("OBJ_FWPM_ID").count,
            firewall: firewall(fw),
            redes: Self.redes(redes),
            enlaceFibraMbps: fibra.instancias("OBJ_ETH_ID").first?["LinkSpeed"].flatMap(Int.init)
        )
    }

    // MARK: - Inicio de sesión

    /// El panel no envía la contraseña: envía SHA-256(contraseña + token), con el token que da el
    /// router en cada intento.
    public static func contrasenaCifrada(_ contrasena: String, token: String) -> String {
        SHA256.hash(data: Data((contrasena + token).utf8)).map { String(format: "%02x", $0) }.joined()
    }
}

/// Habla con el router por HTTP. No guarda la contraseña: la recibe en cada inicio de sesión.
public actor ClienteZTEH3600 {
    public let base: URL
    private let sesion: URLSession

    public init(base: URL = URL(string: "http://192.168.1.1")!, configuracion: URLSessionConfiguration = .ephemeral) {
        self.base = base
        configuracion.httpCookieAcceptPolicy = .always
        configuracion.httpShouldSetCookies = true
        configuracion.timeoutIntervalForRequest = 8
        self.sesion = URLSession(configuration: configuracion)
    }

    private func url(_ tipo: String, _ etiqueta: String, extra: String = "") -> URL {
        let marca = Int(Date().timeIntervalSince1970 * 1000)
        return URL(string: "\(base.absoluteString)/?_type=\(tipo)&_tag=\(etiqueta)\(extra)&_=\(marca)")!
    }

    private struct EstadoInicio: Decodable {
        let sess_token: String?
        let loginErrMsg: String?
        let lockingTime: Int?
        let login_need_refresh: Bool?
    }

    public func iniciarSesion(usuario: String, contrasena: String) async throws {
        let (d1, _) = try await sesion.data(from: url("loginData", "login_entry"))
        let inicio = try JSONDecoder().decode(EstadoInicio.self, from: d1)
        if let espera = inicio.lockingTime, espera > 0 { throw ErrorZTE.bloqueado(segundos: espera) }
        guard let sesionToken = inicio.sess_token else { throw ErrorZTE.respuestaInesperada("sin sess_token") }

        let (d2, _) = try await sesion.data(from: url("loginData", "login_token"))
        let token = try LectorXMLZTE.leer(d2).texto
        guard !token.isEmpty else { throw ErrorZTE.respuestaInesperada("sin token de inicio") }

        var peticion = URLRequest(url: url("loginData", "login_entry"))
        peticion.httpMethod = "POST"
        peticion.setValue("application/x-www-form-urlencoded; charset=UTF-8", forHTTPHeaderField: "Content-Type")
        let campos = [
            "Password": ZTEH3600.contrasenaCifrada(contrasena, token: token),
            "Username": usuario,
            "_sessionTOKEN": sesionToken,
            "action": "login",
        ]
        peticion.httpBody = Self.formulario(campos).data(using: .utf8)
        let (d3, _) = try await sesion.data(for: peticion)
        let respuesta = try JSONDecoder().decode(EstadoInicio.self, from: d3)
        if respuesta.login_need_refresh == true { return }
        if let espera = respuesta.lockingTime, espera > 0 { throw ErrorZTE.bloqueado(segundos: espera) }
        throw ErrorZTE.credencialesIncorrectas(respuesta.loginErrMsg ?? "")
    }

    public func leer(_ pagina: ZTEH3600.Pagina) async throws -> RespuestaZTE {
        _ = try await sesion.data(from: url("menuView", pagina.vista, extra: "&Menu3Location=0"))
        let (datos, _) = try await sesion.data(from: url("menuData", pagina.datos))
        let respuesta = try LectorXMLZTE.leer(datos)
        if respuesta.sesionCaducada { throw ErrorZTE.sesionCaducada }
        return respuesta
    }

    public func aparatos() async throws -> [Aparato] {
        ZTEH3600.aparatos(wifi: try await leer(.aparatosWiFi), cable: try await leer(.aparatosCable))
    }

    public func configuracion() async throws -> ConfiguracionRouter {
        ZTEH3600.configuracion(
            redes: try await leer(.redesWiFi), upnp: try await leer(.upnp), firewall: try await leer(.firewall),
            dmz: try await leer(.dmz), reenvios: try await leer(.reenvioPuertos), fibra: try await leer(.fibra)
        )
    }

    static func formulario(_ campos: [String: String]) -> String {
        var permitidos = CharacterSet.alphanumerics
        permitidos.insert(charactersIn: "-._~")
        return campos.sorted { $0.key < $1.key }
            .map { "\($0.key)=\($0.value.addingPercentEncoding(withAllowedCharacters: permitidos) ?? "")" }
            .joined(separator: "&")
    }
}
