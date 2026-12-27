import RedKit
import SwiftUI

@main
struct RedDeCasaApp: App {
    @State private var estado = EstadoApp(demo: CommandLine.arguments.contains("--demo"))

    var body: some Scene {
        WindowGroup("Red de casa", id: "principal") {
            VistaPrincipal()
                .environment(estado)
                .preferredColorScheme(AspectoForzado.esquema)
                .frame(minWidth: 760, minHeight: 520)
                .task { await estado.revisar() }
        }
        MenuBarExtra {
            VistaBarraMenu().environment(estado)
                .preferredColorScheme(AspectoForzado.esquema)
        } label: {
            Image(systemName: estado.resumen.nivel.simbolo)
        }
        .menuBarExtraStyle(.window)
    }
}

enum Seccion: String, CaseIterable, Identifiable {
    case inicio, aparatos, seguridad, velocidad, wifi, ajustes
    var id: String { rawValue }

    var titulo: String {
        switch self {
        case .inicio: "Resumen"
        case .aparatos: "Quién está en casa"
        case .seguridad: "¿Estoy seguro?"
        case .velocidad: "¿Me dan lo que pago?"
        case .wifi: "Mi Wi-Fi"
        case .ajustes: "Mi router"
        }
    }

    var simbolo: String {
        switch self {
        case .inicio: "house"
        case .aparatos: "person.2"
        case .seguridad: "lock.shield"
        case .velocidad: "speedometer"
        case .wifi: "wifi"
        case .ajustes: "wifi.router"
        }
    }
}

struct VistaPrincipal: View {
    @Environment(EstadoApp.self) private var estado
    @State private var seccion: Seccion? = .inicio
    // En el recorrido grabado la barra lateral se queda abierta: es lo que enseña las pestañas.
    @State private var columnas: NavigationSplitViewVisibility = Recorrido.activo ? .all : .automatic
    @Environment(\.accessibilityReduceMotion) private var reducir

    var body: some View {
        NavigationSplitView(columnVisibility: $columnas) {
            List(Seccion.allCases, selection: $seccion) { s in
                Label(s.titulo, systemImage: s.simbolo).tag(s)
                    .accessibilityIdentifier("seccion-\(s.rawValue)")
            }
            .navigationSplitViewColumnWidth(min: 200, ideal: 220)
            .safeAreaInset(edge: .bottom) {
                if estado.esDemo {
                    Label("Modo demostración: datos inventados", systemImage: "theatermasks")
                        .font(.caption).foregroundStyle(.secondary).padding(8)
                        .accessibilityIdentifier("aviso-demo")
                }
            }
        } detail: {
            ScrollView {
                Group {
                    switch seccion ?? .inicio {
                    case .inicio: VistaInicio(seccion: $seccion)
                    case .aparatos: VistaAparatos()
                    case .seguridad: VistaSeguridad()
                    case .velocidad: VistaVelocidad()
                    case .wifi: VistaWiFi()
                    case .ajustes: VistaRouter()
                    }
                }
                .padding(24)
                .frame(maxWidth: 720, alignment: .leading)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .animation(Movimiento.animacion(Movimiento.muelle, reducir: reducir), value: estado.resumen.nivel)
            .background { FondoVivo(nivel: estado.resumen.nivel) }
            .task { await Recorrido.hacer(ir: { seccion = $0 }, estado: estado) }
            .toolbar {
                Button {
                    Task { await estado.revisar() }
                } label: {
                    Label("Revisar", systemImage: "arrow.clockwise")
                }
                .disabled(estado.revisando)
                .accessibilityIdentifier("boton-revisar")
            }
        }
    }
}
