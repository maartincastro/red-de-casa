import RedKit
import SwiftUI

extension Nivel {
    var color: Color {
        switch self {
        case .bien: .green
        case .atencion: .orange
        case .problema: .red
        }
    }

    var simbolo: String {
        switch self {
        case .bien: "checkmark.circle.fill"
        case .atencion: "exclamationmark.triangle.fill"
        case .problema: "xmark.octagon.fill"
        }
    }
}

/// Una conclusión con su semáforo, su explicación y, si hay, qué hacer.
struct TarjetaVeredicto: View {
    let veredicto: Veredicto
    var grande = false
    var identificador: String?

    var body: some View {
        HStack(alignment: grande ? .center : .top, spacing: 14) {
            if grande {
                Semaforo(nivel: veredicto.nivel, tamano: 52)
            } else {
                Image(systemName: veredicto.nivel.simbolo)
                    .font(.title2)
                    .foregroundStyle(veredicto.nivel.color)
                    .contentTransition(.symbolEffect(.replace))
                    .accessibilityLabel(veredicto.nivel.nombre)
            }
            VStack(alignment: .leading, spacing: 6) {
                Text(veredicto.titulo)
                    .font(grande ? .title.bold() : .headline)
                    .contentTransition(.opacity)
                    .accessibilityIdentifier(identificador.map { "\($0)-titulo" } ?? "")
                Text(veredicto.explicacion).foregroundStyle(.secondary)
                if let consejo = veredicto.consejo {
                    Label(consejo, systemImage: "lightbulb")
                        .padding(.top, 2)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(grande ? 18 : 14)
        .cristal(radio: grande ? 20 : 14, tinte: veredicto.nivel.color.opacity(grande ? 0.16 : 0.10))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(identificador ?? "")
    }
}

/// Una palabra técnica que se explica al pasar el ratón o al pulsarla.
struct Termino: View {
    let palabra: String
    @State private var abierto = false

    var body: some View {
        Button { abierto.toggle() } label: {
            HStack(spacing: 2) {
                Text(palabra)
                Image(systemName: "questionmark.circle").font(.caption)
            }
        }
        .buttonStyle(.plain)
        .foregroundStyle(.tint)
        .help(Glosario.definicion(palabra) ?? palabra)
        .popover(isPresented: $abierto) {
            Text(Glosario.definicion(palabra) ?? "")
                .padding()
                .frame(width: 280)
        }
    }
}

enum Glosario {
    static let entradas: [String: String] = [
        "dBm": "La intensidad de la señal. Cuanto más cerca de 0, mejor: −40 es pegado al router; −80 es casi sin señal.",
        "canal": "El Wi-Fi se reparte en «carriles». Si tus vecinos usan el mismo, os estorbáis.",
        "5 GHz": "La banda rápida del Wi-Fi. Llega menos lejos que la de 2,4 GHz, pero va mucho más rápido.",
        "2,4 GHz": "La banda lenta del Wi-Fi. Atraviesa mejor las paredes, pero va más lenta y hay más interferencias.",
        "Mb/s": "Megabits por segundo: la velocidad. Un vídeo en 4K necesita unos 25 Mb/s.",
        "latencia": "Lo que tarda un mensaje en ir y volver. Importa para videollamadas y juegos.",
        "UPnP": "Una función que deja a los aparatos abrir puertas hacia Internet sin preguntarte.",
        "DMZ": "Un ajuste que deja un aparato expuesto entero a Internet, sin la protección del router.",
        "WPA2": "El cifrado del Wi-Fi. WPA2 es seguro; WPA3 es la versión moderna.",
        "MAC": "El número de serie de red de cada aparato. Los móviles modernos se inventan uno distinto por red.",
    ]

    static func definicion(_ palabra: String) -> String? { entradas[palabra] }
}

struct Encabezado: View {
    let titulo: String
    let subtitulo: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(titulo).font(.largeTitle.bold())
            Text(subtitulo).foregroundStyle(.secondary)
        }
        .padding(.bottom, 8)
    }
}
