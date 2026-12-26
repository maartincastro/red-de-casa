import Foundation

public struct InformeSeguridad: Equatable, Sendable {
    /// Nota del 1 al 10.
    public let nota: Int
    public let hallazgos: [Veredicto]

    public var resumen: Veredicto {
        let peor = hallazgos.map(\.nivel).max() ?? .bien
        let titulo: String
        switch peor {
        case .bien: titulo = "Tu router está bien protegido (\(nota)/10)"
        case .atencion: titulo = "Tu router está protegido, con algún detalle que mejorar (\(nota)/10)"
        case .problema: titulo = "Tu router tiene puertas abiertas (\(nota)/10)"
        }
        let pendientes = hallazgos.filter { $0.nivel > .bien }.count
        let explicacion = pendientes == 0
            ? "He revisado el cifrado del Wi-Fi, los puertos abiertos hacia Internet y el cortafuegos."
            : "Hay \(pendientes) cosa\(pendientes == 1 ? "" : "s") que conviene mirar."
        return Veredicto(nivel: peor, titulo: titulo, explicacion: explicacion)
    }
}

public enum Seguridad {
    /// Revisa los ajustes del router.
    ///
    /// - Parameter claveDeFabrica: la clave del Wi-Fi es la de la pegatina. `nil` si no se sabe.
    public static func evaluar(_ c: ConfiguracionRouter, claveDeFabrica: Bool? = nil) -> InformeSeguridad {
        var hallazgos: [Veredicto] = []
        var nota = 10

        let activas = c.redes.filter(\.activa)
        for red in activas {
            let nombre = red.banda.map { "La red de \($0.rawValue)" } ?? "La red \(red.alias)"
            switch red.cifrado {
            case .abierta:
                nota -= 6
                hallazgos.append(Veredicto(
                    nivel: .problema,
                    titulo: "\(nombre) no tiene contraseña",
                    explicacion: "Cualquiera que pase cerca puede conectarse y ver lo que no vaya cifrado.",
                    consejo: "En el router, pon la seguridad en «WPA2-PSK/WPA3-SAE» (o «WPA2-PSK-AES») y una contraseña larga."
                ))
            case .wep:
                nota -= 5
                hallazgos.append(Veredicto(
                    nivel: .problema,
                    titulo: "\(nombre) usa WEP, que se rompe en minutos",
                    explicacion: "WEP es de 1999: hoy se descifra con programas gratuitos.",
                    consejo: "Cámbialo a «WPA2-PSK/WPA3-SAE» o «WPA2-PSK-AES»."
                ))
            case .wpaTKIP:
                nota -= 3
                hallazgos.append(Veredicto(
                    nivel: .problema,
                    titulo: "\(nombre) usa un cifrado antiguo (TKIP)",
                    explicacion: "TKIP tiene fallos conocidos y además frena el Wi-Fi.",
                    consejo: "Cámbialo a «WPA2-PSK-AES» o, mejor, «WPA2-PSK/WPA3-SAE»."
                ))
            case .wpa2:
                hallazgos.append(Veredicto(
                    nivel: .bien,
                    titulo: "\(nombre) usa WPA2, que es seguro",
                    explicacion: "Con una buena contraseña, WPA2 con AES aguanta. WPA3 es más moderno y protege mejor contra quien intenta adivinar la clave.",
                    consejo: "Si tus aparatos lo admiten, el modo mixto «WPA2/WPA3» suma WPA3 sin dejar fuera a los antiguos."
                ))
            case .wpa2wpa3, .wpa3:
                hallazgos.append(Veredicto(nivel: .bien, titulo: "\(nombre) usa WPA3", explicacion: "Es el cifrado más moderno."))
            case .desconocido(let texto):
                hallazgos.append(Veredicto(nivel: .atencion, titulo: "\(nombre): no reconozco su cifrado", explicacion: "El router dice «\(texto)»."))
            }
        }

        if c.dmzActiva {
            nota -= 3
            hallazgos.append(Veredicto(
                nivel: .problema,
                titulo: "Hay un aparato expuesto entero a Internet (DMZ)",
                explicacion: "La DMZ manda a un aparato todo lo que llega de Internet: queda sin la protección del router.",
                consejo: "Apaga la DMZ salvo que sepas para qué la pusiste."
            ))
        }
        if c.puertosReenviados > 0 {
            nota -= min(3, c.puertosReenviados)
            hallazgos.append(Veredicto(
                nivel: .atencion,
                titulo: "Hay \(c.puertosReenviados) puerta\(c.puertosReenviados == 1 ? "" : "s") abierta\(c.puertosReenviados == 1 ? "" : "s") hacia Internet",
                explicacion: "Alguien configuró el router para dejar pasar conexiones de fuera hacia un aparato de casa (reenvío de puertos).",
                consejo: "Si no sabes para qué está, bórrala. Si es para una cámara o un servidor, que tenga la contraseña cambiada y esté actualizado."
            ))
        }
        if c.upnpActivo {
            nota -= 1
            hallazgos.append(Veredicto(
                nivel: .atencion,
                titulo: "Los aparatos pueden abrir puertas solos (UPnP)",
                explicacion: "Con UPnP, cualquier aparato de casa puede abrir puertos hacia Internet sin preguntarte. Es cómodo para consolas, pero un aparato con virus también puede hacerlo.",
                consejo: "Si no juegas online ni usas nada que lo necesite, apágalo."
            ))
        }
        switch c.firewall {
        case .bajo, .apagado:
            nota -= 2
            hallazgos.append(Veredicto(
                nivel: .atencion,
                titulo: "El cortafuegos está \(c.firewall == .apagado ? "apagado" : "en nivel bajo")",
                explicacion: "El cortafuegos frena conexiones raras que llegan de Internet.",
                consejo: "Ponlo en el nivel medio, que es el recomendado."
            ))
        case .alto, .medio, .desconocido:
            break
        }
        if claveDeFabrica == true {
            nota -= 1
            hallazgos.append(Veredicto(
                nivel: .atencion,
                titulo: "La clave del Wi-Fi es la de la pegatina",
                explicacion: "Cualquiera que vea el router (una visita, un técnico, una foto) la tiene.",
                consejo: "Cámbiala por una frase larga que te sea fácil de recordar. Tendrás que volver a conectar los aparatos."
            ))
        }

        return InformeSeguridad(nota: max(1, min(10, nota)), hallazgos: hallazgos.sorted { $0.nivel > $1.nivel })
    }
}
