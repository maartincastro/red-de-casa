import Foundation
import Testing
@testable import RedKit

@Suite("Diagnóstico en lenguaje normal")
struct DiagnosticoTests {
    @Test("Umbrales de señal", arguments: [
        (-40, CalidadSenal.excelente), (-50, .excelente), (-51, .buena), (-55, .buena),
        (-60, .buena), (-61, .regular), (-70, .regular), (-71, .mala), (-90, .mala),
    ])
    func umbrales(dBm: Int, esperada: CalidadSenal) {
        #expect(CalidadSenal.de(dBm: dBm) == esperada)
    }

    @Test("Señal buena en 5 GHz: todo bien y sin consejo")
    func senalBuena() {
        let v = Diagnostico.wifi(wifi(-55))
        #expect(v.nivel == .bien)
        #expect(v.titulo == "La señal Wi-Fi es buena")
        #expect(v.consejo == nil)
    }

    @Test("En 2,4 GHz avisa aunque la señal sea buena, y dice cómo pasar a 5 GHz")
    func banda24() {
        let v = Diagnostico.wifi(wifi(-45, banda: .ghz24))
        #expect(v.nivel == .atencion)
        #expect(v.consejo?.contains("5 GHz") == true)
    }

    @Test("Señal mala es un problema")
    func senalMala() {
        #expect(Diagnostico.wifi(wifi(-80)).nivel == .problema)
    }

    @Test("Por cable y al 90 %: te llega lo que pagas")
    func cableBien() {
        let v = Diagnostico.velocidad(medicion(900, cable: true), tarifaMbps: 1000)
        #expect(v.nivel == .bien)
        #expect(v.titulo == "Te llega lo que pagas")
    }

    @Test("Por cable y al 50 %: problema y consejo de reclamar")
    func cableMal() {
        let v = Diagnostico.velocidad(medicion(500, cable: true), tarifaMbps: 1000)
        #expect(v.nivel == .problema)
        #expect(v.consejo?.contains("reclama") == true)
    }

    @Test("Por Wi-Fi nunca culpa a la compañía", arguments: [100.0, 341, 590, 713, 990])
    func wifiNoCulpaALaCompania(bajada: Double) {
        let v = Diagnostico.velocidad(medicion(bajada), tarifaMbps: 1000)
        #expect(v.nivel != .problema)
        #expect(!v.titulo.contains("Te llega lo que pagas"))
        #expect(v.consejo?.contains("reclama") != true)
    }

    @Test("Los dos casos reales del 26/12/2026: 341 y 713 Mb/s por Wi-Fi con 1 Gb")
    func casosReales() {
        let lenta = Diagnostico.velocidad(medicion(341), tarifaMbps: 1000)
        #expect(lenta.nivel == .atencion)
        #expect(lenta.explicacion.contains("34 %"))
        #expect(lenta.consejo?.contains("cable") == true)

        let rapida = Diagnostico.velocidad(medicion(713), tarifaMbps: 1000)
        #expect(rapida.nivel == .bien)
        #expect(rapida.titulo == "Va bien para ser Wi-Fi")
    }

    @Test("Sin tarifa no juzga: pide la tarifa")
    func sinTarifa() {
        let v = Diagnostico.velocidad(medicion(300), tarifaMbps: nil)
        #expect(v.nivel == .bien)
        #expect(v.consejo?.contains("contratado") == true)
    }

    @Test("Ningún veredicto se contradice: si es «bien» no trae consejo de arreglar nada urgente")
    func coherencia() {
        for bajada in stride(from: 0.0, through: 1200, by: 25) {
            for cable in [true, false] {
                let v = Diagnostico.velocidad(medicion(bajada, cable: cable), tarifaMbps: 1000)
                if v.nivel == .bien { #expect(v.consejo == nil, "bajada \(bajada) cable \(cable)") }
                if v.nivel == .problema { #expect(cable, "sin cable no puede ser problema de la compañía") }
            }
        }
    }

    @Test("Latencia")
    func latencia() {
        #expect(Diagnostico.latencia(12).nivel == .bien)
        #expect(Diagnostico.latencia(49).titulo == "Respuesta normal (49 ms)")
        #expect(Diagnostico.latencia(120).nivel == .atencion)
    }

    @Test("La portada coge lo peor y cuenta cuántas cosas más hay")
    func resumen() {
        let r = Diagnostico.resumen([
            Veredicto(nivel: .bien, titulo: "a", explicacion: ""),
            Veredicto(nivel: .atencion, titulo: "b", explicacion: "x"),
            Veredicto(nivel: .atencion, titulo: "c", explicacion: ""),
        ])
        #expect(r.nivel == .atencion)
        #expect(r.titulo == "b (y 1 cosa más)")
        #expect(Diagnostico.resumen([Veredicto(nivel: .bien, titulo: "a", explicacion: "")]).titulo == "Tu red está bien")
        #expect(Diagnostico.resumen([]).nivel == .atencion)
    }
}
