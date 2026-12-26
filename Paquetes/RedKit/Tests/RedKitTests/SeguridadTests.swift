import Testing
@testable import RedKit

@Suite("Seguridad del router")
struct SeguridadTests {
    func config(upnp: Bool = false, dmz: Bool = false, puertos: Int = 0, firewall: NivelFirewall = .medio, cifrado: Cifrado = .wpa2) -> ConfiguracionRouter {
        ConfiguracionRouter(upnpActivo: upnp, dmzActiva: dmz, puertosReenviados: puertos, firewall: firewall,
                            redes: [RedWiFi(alias: "SSID5", banda: .ghz5, activa: true, cifrado: cifrado),
                                    RedWiFi(alias: "SSID6", banda: .ghz5, activa: false, cifrado: .abierta)],
                            enlaceFibraMbps: 1000)
    }

    @Test("Router como el de la demo: 10/10, y si la clave es de fábrica 9/10")
    func demo() {
        #expect(Seguridad.evaluar(Demo.router).nota == 10)
        #expect(Seguridad.evaluar(Demo.router).resumen.nivel == .bien)
        let conPegatina = Seguridad.evaluar(Demo.router, claveDeFabrica: true)
        #expect(conPegatina.nota == 9)
        #expect(conPegatina.hallazgos.first?.titulo == "La clave del Wi-Fi es la de la pegatina")
    }

    @Test("Las redes apagadas no cuentan aunque estén abiertas")
    func redesApagadas() {
        #expect(!Seguridad.evaluar(config()).hallazgos.contains { $0.titulo.contains("no tiene contraseña") })
    }

    @Test("Red abierta y DMZ: problema y nota baja")
    func peligroso() {
        let i = Seguridad.evaluar(config(dmz: true, cifrado: .abierta))
        #expect(i.nota == 1)
        #expect(i.resumen.nivel == .problema)
        #expect(i.hallazgos.first?.nivel == .problema, "lo grave va primero")
    }

    @Test("Cada ajuste flojo resta y lo explica", arguments: [
        (true, false, 0, NivelFirewall.medio, 9),
        (false, false, 2, .medio, 8),
        (false, false, 10, .medio, 7),
        (false, false, 0, .bajo, 8),
        (true, false, 1, .apagado, 6),
    ])
    func resta(upnp: Bool, dmz: Bool, puertos: Int, firewall: NivelFirewall, nota: Int) {
        let i = Seguridad.evaluar(config(upnp: upnp, dmz: dmz, puertos: puertos, firewall: firewall))
        #expect(i.nota == nota)
        #expect(i.hallazgos.allSatisfy { $0.nivel == .bien || $0.consejo != nil }, "todo lo que hay que mirar dice cómo arreglarlo")
    }

    @Test("WPA2 está bien pero sugiere WPA3")
    func wpa2() {
        let h = Seguridad.evaluar(config()).hallazgos.first { $0.titulo.contains("WPA2") }
        #expect(h?.nivel == .bien)
        #expect(h?.consejo?.contains("WPA3") == true)
    }

    @Test("Una puerta / dos puertas: el plural está bien")
    func plural() {
        #expect(Seguridad.evaluar(config(puertos: 1)).hallazgos.contains { $0.titulo == "Hay 1 puerta abierta hacia Internet" })
        #expect(Seguridad.evaluar(config(puertos: 3)).hallazgos.contains { $0.titulo == "Hay 3 puertas abiertas hacia Internet" })
    }
}
