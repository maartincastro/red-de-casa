import Foundation

/// Calidad de la señal Wi-Fi en palabras.
public enum CalidadSenal: Equatable, Sendable {
    case excelente, buena, regular, mala

    /// Umbrales habituales: por encima de −50 dBm vas sobrado; por debajo de −70 se nota.
    public static func de(dBm: Int) -> CalidadSenal {
        switch dBm {
        case (-50)...: .excelente
        case (-60)...: .buena
        case (-70)...: .regular
        default: .mala
        }
    }

    public var nombre: String {
        switch self {
        case .excelente: "excelente"
        case .buena: "buena"
        case .regular: "regular"
        case .mala: "mala"
        }
    }
}

public enum Diagnostico {
    /// Traduce el estado del Wi-Fi a una conclusión.
    public static func wifi(_ w: EstadoWiFi) -> Veredicto {
        let calidad = CalidadSenal.de(dBm: w.senalDBm)
        let banda = w.banda == .ghz24
            ? " Estás en 2,4 GHz, que llega más lejos pero es mucho más lenta que 5 GHz."
            : ""
        switch calidad {
        case .excelente, .buena:
            return Veredicto(
                nivel: w.banda == .ghz24 ? .atencion : .bien,
                titulo: "La señal Wi-Fi es \(calidad.nombre)",
                explicacion: "Te llega a \(w.senalDBm) dBm por el canal \(w.canal) (\(w.banda.rawValue), \(w.anchoMHz) MHz).\(banda)",
                consejo: w.banda == .ghz24 ? "Si el router tiene una red de 5 GHz (suele llamarse igual con «PLUS» o «5G»), conéctate a ella." : nil
            )
        case .regular:
            return Veredicto(
                nivel: .atencion,
                titulo: "La señal Wi-Fi es regular",
                explicacion: "Te llega a \(w.senalDBm) dBm. Con esta señal la velocidad baja y puede cortarse a ratos.\(banda)",
                consejo: "Acércate al router o quita obstáculos (paredes gruesas, muebles metálicos, peceras). Si pasa en toda la casa, un repetidor o un sistema mesh lo arregla."
            )
        case .mala:
            return Veredicto(
                nivel: .problema,
                titulo: "Casi no te llega el Wi-Fi",
                explicacion: "Te llega a \(w.senalDBm) dBm: es muy poco y la conexión será lenta e inestable.",
                consejo: "Ponte más cerca del router. Si en esta zona lo necesitas a menudo, un repetidor o un sistema mesh es lo que hace falta."
            )
        }
    }

    /// Compara una prueba de velocidad con lo que se paga.
    ///
    /// - Parameter tarifaMbps: velocidad contratada de bajada. `nil` si no se sabe.
    public static func velocidad(_ m: MedicionVelocidad, tarifaMbps: Double?) -> Veredicto {
        let bajada = Int(m.bajadaMbps.rounded())
        let subida = Int(m.subidaMbps.rounded())
        guard let tarifa = tarifaMbps, tarifa > 0 else {
            return Veredicto(
                nivel: .bien,
                titulo: "Te llegan \(bajada) Mb/s",
                explicacion: "Bajada \(bajada) Mb/s y subida \(subida) Mb/s.",
                consejo: "Dime cuánto tienes contratado y te digo si te llega lo que pagas."
            )
        }
        let tarifaTexto = Int(tarifa.rounded())
        let porcentaje = Int((m.bajadaMbps / tarifa * 100).rounded())

        if m.porCable {
            if porcentaje >= 80 {
                return Veredicto(
                    nivel: .bien,
                    titulo: "Te llega lo que pagas",
                    explicacion: "Por cable bajas a \(bajada) Mb/s, el \(porcentaje) % de tus \(tarifaTexto) Mb/s. Siempre se pierde algo por el camino; por encima del 80 % es normal."
                )
            }
            return Veredicto(
                nivel: .problema,
                titulo: "Te llega menos de lo que pagas",
                explicacion: "Por cable bajas a \(bajada) Mb/s, solo el \(porcentaje) % de tus \(tarifaTexto) Mb/s. Por cable no hay excusa del Wi-Fi.",
                consejo: "Repite la prueba a otra hora y sin otros aparatos descargando. Si sigue igual, guarda el informe y reclama a tu compañía."
            )
        }

        // Por Wi-Fi no se puede culpar a la compañía: el Wi-Fi casi nunca da la fibra entera.
        if porcentaje >= 60 {
            return Veredicto(
                nivel: .bien,
                titulo: "Va bien para ser Wi-Fi",
                explicacion: "Bajas a \(bajada) Mb/s, el \(porcentaje) % de tus \(tarifaTexto) Mb/s. Por Wi-Fi es raro llegar al 100 %."
            )
        }
        return Veredicto(
            nivel: .atencion,
            titulo: "Por Wi-Fi te llega bastante menos de lo que pagas",
            explicacion: "Bajas a \(bajada) Mb/s, el \(porcentaje) % de tus \(tarifaTexto) Mb/s. Por Wi-Fi no se sabe si el freno es el Wi-Fi o la línea.",
            consejo: "Haz una prueba con el Mac conectado al router por cable: si por cable llega cerca de \(tarifaTexto), el freno es el Wi-Fi."
        )
    }

    /// Latencia: lo que tarda en ir y volver un mensaje. Importa para videollamadas y juegos.
    public static func latencia(_ ms: Double) -> Veredicto {
        let valor = Int(ms.rounded())
        switch ms {
        case ..<30:
            return Veredicto(nivel: .bien, titulo: "Respuesta rápida (\(valor) ms)", explicacion: "Lo que tarda un mensaje en ir y volver es bajo: bien para videollamadas y juegos.")
        case ..<80:
            return Veredicto(nivel: .bien, titulo: "Respuesta normal (\(valor) ms)", explicacion: "Lo que tarda un mensaje en ir y volver es aceptable. Ojo: depende de lo lejos que esté el servidor de la prueba.")
        default:
            return Veredicto(nivel: .atencion, titulo: "Respuesta lenta (\(valor) ms)", explicacion: "Los mensajes tardan en ir y volver: se notará en videollamadas y juegos.", consejo: "Repite la prueba. Si sigue alta, puede ser el Wi-Fi o la línea.")
        }
    }

    /// El semáforo de la portada: lo peor de todo lo que se sabe.
    public static func resumen(_ veredictos: [Veredicto]) -> Veredicto {
        guard let peor = veredictos.max(by: { $0.nivel < $1.nivel }) else {
            return Veredicto(nivel: .atencion, titulo: "Aún no sé nada de tu red", explicacion: "Pulsa «Revisar» para empezar.")
        }
        if peor.nivel == .bien {
            return Veredicto(nivel: .bien, titulo: "Tu red está bien", explicacion: "No he encontrado nada que arreglar.")
        }
        let cuantos = veredictos.filter { $0.nivel == peor.nivel }.count
        let mas = cuantos > 1 ? " (y \(cuantos - 1) cosa\(cuantos > 2 ? "s" : "") más)" : ""
        return Veredicto(nivel: peor.nivel, titulo: peor.titulo + mas, explicacion: peor.explicacion, consejo: peor.consejo)
    }
}
