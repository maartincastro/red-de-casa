import Foundation

/// Una casa inventada para el modo demostración, las capturas y los tests de la interfaz.
///
/// Todo es falso: las MAC acaban en `00:00:xx` (fabricante real, aparato inventado) o son privadas
/// (`02:…`), y las IP son de la red `10.20.30.x`. El guardián de privacidad solo deja pasar esto.
public enum Demo {
    public static let aparatos: [Aparato] = [
        Aparato(mac: "98:03:8E:00:00:01", ip: "10.20.30.11", nombreDeRed: "C200", conexion: .wifi(.ghz24)),
        Aparato(mac: "94:3A:91:00:00:02", ip: "10.20.30.12", nombreDeRed: nil, conexion: .wifi(.ghz5)),
        Aparato(mac: "40:1C:83:00:00:03", ip: "10.20.30.13", nombreDeRed: "portatil-salon", conexion: .wifi(.ghz5)),
        Aparato(mac: "02:00:00:00:00:04", ip: "10.20.30.14", nombreDeRed: "iPhone", conexion: .wifi(.ghz5)),
        Aparato(mac: "D4:5E:EC:00:00:05", ip: "10.20.30.15", nombreDeRed: "MITV", conexion: .cable(puerto: "LAN2")),
        Aparato(mac: "C8:4A:A0:00:00:06", ip: "10.20.30.16", nombreDeRed: nil, conexion: .cable(puerto: "LAN1")),
    ]

    public static let wifi = EstadoWiFi(senalDBm: -55, ruidoDBm: -97, canal: 60, anchoMHz: 80, banda: .ghz5, velocidadEnlaceMbps: 576)

    public static let velocidad = MedicionVelocidad(
        bajadaMbps: 341, subidaMbps: 168, latenciaMs: 49, porCable: false,
        fecha: Date(timeIntervalSince1970: 1_798_300_000)
    )

    public static let tarifaMbps: Double = 1000

    public static let router = ConfiguracionRouter(
        upnpActivo: false, dmzActiva: false, puertosReenviados: 0, firewall: .medio,
        redes: [
            RedWiFi(alias: "SSID1", banda: .ghz24, activa: true, cifrado: .wpa2),
            RedWiFi(alias: "SSID5", banda: .ghz5, activa: true, cifrado: .wpa2),
        ],
        enlaceFibraMbps: 1000
    )
}
