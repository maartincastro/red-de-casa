import Foundation
import Testing
@testable import RedKit

@Suite("Fabricantes y lectores")
struct FabricantesYLectoresTests {
    @Test("Los aparatos de la demo tienen nombres que entiende cualquiera", arguments: zip(Demo.aparatos, [
        "Cámara TP-Link", "Aparato de Amazon (Echo, Fire TV…)", "Ordenador (tarjeta Intel)", "Móvil", "Tele Xiaomi", "PlayStation",
    ]))
    func nombres(aparato: Aparato, esperado: String) {
        #expect(Fabricantes.identificar(mac: aparato.mac, nombreDeRed: aparato.nombreDeRed).nombre == esperado)
    }

    @Test("MAC privada: no inventa fabricante")
    func privada() {
        let i = Fabricantes.identificar(mac: "02:00:00:00:00:04", nombreDeRed: nil)
        #expect(i.macPrivada)
        #expect(i.fabricante == nil)
        #expect(i.nombre == "Aparato con dirección privada")
    }

    @Test("Acepta MAC en minúsculas y con guiones")
    func formatos() {
        #expect(Fabricantes.fabricante(de: "c8-4a-a0-00-00-06") == "Sony Interactive Entertainment")
    }

    @Test("Fabricante desconocido: usa el nombre de red o lo dice")
    func desconocido() {
        #expect(Fabricantes.identificar(mac: "00:11:22:00:00:01", nombreDeRed: "nevera").nombre == "nevera")
        #expect(Fabricantes.identificar(mac: "00:11:22:00:00:01", nombreDeRed: nil).nombre == "Aparato sin identificar")
    }

    @Test("networkQuality: pasa de bits/s a Mb/s y distingue Wi-Fi de cable")
    func networkQuality() throws {
        let datos = try Fixture.datos("networkquality-wifi.json")
        let m = try LectorNetworkQuality.leer(datos)
        #expect(Int(m.bajadaMbps) == 712)
        #expect(Int(m.subidaMbps) == 95)
        #expect(!m.porCable)
        #expect(try LectorNetworkQuality.leer(datos, interfazWiFi: "en1").porCable)
    }

    @Test("ARP: completa ceros y descarta difusión, multicast e incompletos")
    func arp() throws {
        let lista = LectorARP.leer(try Fixture.texto("arp.txt"))
        #expect(lista.map(\.ip) == ["10.20.30.1", "10.20.30.11"])
        #expect(lista[1].mac == "98:03:8E:00:00:01")
    }
}
