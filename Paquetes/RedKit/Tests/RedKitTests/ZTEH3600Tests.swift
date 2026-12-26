import Foundation
import Testing
@testable import RedKit

@Suite("Router ZTE H3600 (respuestas reales con datos inventados)")
struct ZTEH3600Tests {
    @Test("Lee los aparatos por Wi-Fi y por cable con su banda o puerto")
    func aparatos() throws {
        let lista = ZTEH3600.aparatos(wifi: try Fixture.zte("accessdev_ssiddev"), cable: try Fixture.zte("accessdev_landevs"))
        #expect(lista.count == 6)
        #expect(lista[0].nombreDeRed == "C200")
        #expect(lista[0].conexion == .wifi(.ghz24))
        #expect(lista[1].nombreDeRed == nil, "nombre vacío → nil")
        #expect(lista[1].conexion == .wifi(.ghz5))
        #expect(lista[4].conexion == .cable(puerto: "LAN2"))
    }

    @Test("Lee los ajustes de seguridad")
    func configuracion() throws {
        let c = ZTEH3600.configuracion(
            redes: try Fixture.zte("wlan_status"), upnp: try Fixture.zte("upnp"), firewall: try Fixture.zte("firewall_config"),
            dmz: try Fixture.zte("firewall_dmz"), reenvios: try Fixture.zte("firewall_portforwarding"), fibra: try Fixture.zte("eth_interface_status")
        )
        #expect(!c.upnpActivo)
        #expect(!c.dmzActiva)
        #expect(c.puertosReenviados == 0)
        #expect(c.firewall == .medio)
        #expect(c.enlaceFibraMbps == 1000)
        #expect(c.redes.count == 8)
        #expect(c.redes.filter(\.activa).map(\.banda) == [.ghz24, .ghz5])
        #expect(c.redes.filter(\.activa).allSatisfy { $0.cifrado == .wpa2 })
        #expect(c == Demo.router.with(redes: c.redes), "la demo cuenta lo mismo que el router real")
    }

    @Test("Detecta la sesión caducada")
    func sesionCaducada() throws {
        #expect(try Fixture.zte("session_timeout").sesionCaducada)
        #expect(try !Fixture.zte("upnp").sesionCaducada)
    }

    @Test("El token de inicio viene como texto en la raíz")
    func token() throws {
        #expect(try Fixture.zte("login_token").texto == "18353798")
    }

    @Test("Contraseña cifrada como en el panel: SHA-256 en hexadecimal de contraseña + token")
    func contrasena() {
        // sha256("abc") es el vector de prueba oficial de NIST.
        #expect(ZTEH3600.contrasenaCifrada("a", token: "bc") == "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad")
    }

    @Test("XML roto da error, no se cuelga")
    func xmlRoto() {
        #expect(throws: ErrorZTE.xmlInvalido) { try LectorXMLZTE.leer(Data("<a><b></a>".utf8)) }
    }

    @Test("Cifrados que conoce", arguments: [
        (["BeaconType": "11i", "11iAuthMode": "PSKAuthentication", "11iEncryptType": "AESEncryption"], Cifrado.wpa2),
        (["BeaconType": "None"], .abierta),
        (["BeaconType": "11i", "11iAuthMode": "PSKandSAEAuthentication"], .wpa2wpa3),
        (["BeaconType": "Raro"], .desconocido("Raro")),
    ])
    func cifrados(instancia: [String: String], esperado: Cifrado) {
        #expect(ZTEH3600.cifrado(instancia) == esperado)
    }
}

extension ConfiguracionRouter {
    func with(redes: [RedWiFi]) -> ConfiguracionRouter {
        ConfiguracionRouter(upnpActivo: upnpActivo, dmzActiva: dmzActiva, puertosReenviados: puertosReenviados,
                            firewall: firewall, redes: redes, enlaceFibraMbps: enlaceFibraMbps)
    }
}
