import RedKit
import SwiftUI

// Cristal y movimiento de la app. En macOS 26 usa Liquid Glass; antes, materiales con la misma forma.
// Mezcla de las tres propuestas de la issue #14: ventana serena (A), semáforo vivo (B) y panel claro (C).

enum Movimiento {
    /// El muelle de toda la app: corto y con un rebote pequeño.
    static let muelle = Animation.spring(duration: 0.35, bounce: 0.15)
    /// Para lo que tiene que notarse (el botón que se convierte en resultado).
    static let muelleVivo = Animation.spring(duration: 0.5, bounce: 0.3)

    static func animacion(_ a: Animation, reducir: Bool) -> Animation? { reducir ? nil : a }

    /// Las pruebas de punta a punta esperan a que la app esté quieta: sin animaciones que no terminan.
    static let sinBucles = CommandLine.arguments.contains("--pruebas")
}

enum TipoCristal {
    /// El normal de macOS: se lee bien sobre cualquier fondo.
    case normal
    /// El más transparente, para el panel de la barra de menús.
    case claro
}

extension View {
    /// Pone cristal detrás de la vista, con forma, tinte y reacción al pulsar.
    @ViewBuilder
    func cristal<S: Shape>(_ forma: S, tipo: TipoCristal = .normal, tinte: Color? = nil, interactivo: Bool = false) -> some View {
        if #available(macOS 26, *) {
            glassEffect(Self.vidrio(tipo: tipo, tinte: tinte, interactivo: interactivo), in: forma)
        } else {
            background {
                ZStack {
                    if tipo == .claro { forma.fill(.thinMaterial) } else { forma.fill(.regularMaterial) }
                    if let tinte { forma.fill(tinte.opacity(0.25)) }
                    forma.stroke(Color.white.opacity(0.18), lineWidth: 1)
                }
            }
        }
    }

    func cristal(radio: CGFloat = 16, tipo: TipoCristal = .normal, tinte: Color? = nil, interactivo: Bool = false) -> some View {
        cristal(RoundedRectangle(cornerRadius: radio, style: .continuous), tipo: tipo, tinte: tinte, interactivo: interactivo)
    }

    @available(macOS 26, *)
    private static func vidrio(tipo: TipoCristal, tinte: Color?, interactivo: Bool) -> Glass {
        var g: Glass = tipo == .claro ? .clear : .regular
        if let tinte { g = g.tint(tinte) }
        if interactivo { g = g.interactive() }
        return g
    }

    /// Botón principal: cristal destacado en macOS 26, el de siempre antes.
    @ViewBuilder
    func botonPrincipal() -> some View {
        if #available(macOS 26, *) { buttonStyle(.glassProminent) } else { buttonStyle(.borderedProminent) }
    }

    /// Botón secundario de cristal.
    @ViewBuilder
    func botonCristal() -> some View {
        if #available(macOS 26, *) { buttonStyle(.glass) } else { buttonStyle(.bordered) }
    }
}

/// Agrupa cristales para que se fundan al acercarse (macOS 26). Antes, solo los apila.
struct GrupoCristal<Contenido: View>: View {
    var separacion: CGFloat = 12
    @ViewBuilder var contenido: Contenido

    var body: some View {
        if #available(macOS 26, *) {
            GlassEffectContainer(spacing: separacion) { contenido }
        } else {
            contenido
        }
    }
}

/// El semáforo: un círculo de cristal teñido del color del estado, con un halo que respira.
struct Semaforo: View {
    let nivel: Nivel
    var tamano: CGFloat = 64
    @Environment(\.accessibilityReduceMotion) private var reducir

    var body: some View {
        ZStack {
            halo
            Image(systemName: nivel.simboloSemaforo)
                .font(.system(size: tamano * 0.42, weight: .bold))
                .foregroundStyle(.white)
                .contentTransition(.symbolEffect(.replace))
                .modifier(AvisoSiEmpeora(nivel: nivel))
                .frame(width: tamano, height: tamano)
                .cristal(Circle(), tinte: nivel.color.opacity(0.75))
        }
        .frame(width: tamano * 1.35, height: tamano * 1.35)
        .animation(Movimiento.animacion(Movimiento.muelle, reducir: reducir), value: nivel)
        .accessibilityElement()
        .accessibilityLabel(nivel.nombre)
    }

    @ViewBuilder
    private var halo: some View {
        let circulo = Circle().fill(nivel.color.opacity(0.35))
        if reducir || Movimiento.sinBucles {
            circulo.frame(width: tamano * 1.15, height: tamano * 1.15).opacity(0.5)
        } else {
            circulo.phaseAnimator([false, true]) { c, fuera in
                c.scaleEffect(fuera ? 1.32 : 1.05).opacity(fuera ? 0.15 : 0.55)
            } animation: { _ in .easeInOut(duration: 1.6) }
            .frame(width: tamano, height: tamano)
        }
    }
}

/// El icono se menea una vez cuando la red empeora; nunca al mejorar.
private struct AvisoSiEmpeora: ViewModifier {
    let nivel: Nivel
    @State private var avisos = 0
    @State private var anterior: Nivel?
    @Environment(\.accessibilityReduceMotion) private var reducir

    func body(content: Content) -> some View {
        Group {
            if #available(macOS 15, *) {
                content.symbolEffect(.wiggle, options: .nonRepeating, value: avisos)
            } else {
                content.symbolEffect(.bounce, value: avisos)
            }
        }
        .onChange(of: nivel, initial: true) { _, nuevo in
            if let anterior, nuevo > anterior, !reducir { avisos += 1 }
            anterior = nuevo
        }
    }
}

extension Nivel {
    /// El icono dentro del semáforo (sin círculo: el círculo es el cristal).
    var simboloSemaforo: String {
        switch self {
        case .bien: "checkmark"
        case .atencion: "exclamationmark"
        case .problema: "xmark"
        }
    }
}

/// Fondo suave de color detrás del contenido, para que el cristal tenga algo que mostrar.
struct FondoVivo: View {
    let nivel: Nivel
    @Environment(\.colorScheme) private var esquema

    var body: some View {
        let fuerza = esquema == .dark ? 0.30 : 0.18
        ZStack {
            Color(nsColor: .windowBackgroundColor)
            RadialGradient(colors: [nivel.color.opacity(fuerza), .clear], center: .topLeading, startRadius: 0, endRadius: 520)
            RadialGradient(colors: [Color.accentColor.opacity(fuerza * 0.8), .clear], center: .bottomTrailing, startRadius: 0, endRadius: 600)
        }
        .ignoresSafeArea()
        .animation(.easeInOut(duration: 0.6), value: nivel)
    }
}

/// Aspecto forzado por argumento: `--claro` o `--oscuro` (para las pruebas y el vídeo).
enum AspectoForzado {
    static var esquema: ColorScheme? {
        let args = CommandLine.arguments
        if args.contains("--oscuro") { return .dark }
        if args.contains("--claro") { return .light }
        return nil
    }
}

extension View {
    /// Las filas entran una a una desde la izquierda, 40 ms entre cada una.
    func entraEnFila(_ indice: Int, aparecido: Bool, reducir: Bool) -> some View {
        opacity(aparecido || reducir ? 1 : 0)
            .offset(x: aparecido || reducir ? 0 : -10)
            .animation(reducir ? nil : Movimiento.muelle.delay(Double(min(indice, 12)) * 0.04), value: aparecido)
    }
}

/// El icono gira mientras se mide (macOS 15 o más; antes se queda quieto).
struct GiraMientras: ViewModifier {
    let activo: Bool
    @Environment(\.accessibilityReduceMotion) private var reducir

    func body(content: Content) -> some View {
        if #available(macOS 15, *) {
            content.symbolEffect(.rotate, isActive: activo && !reducir)
        } else {
            content
        }
    }
}
