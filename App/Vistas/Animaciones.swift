import RedKit
import SwiftUI

// Animaciones que se notan, pero con medida: todas se paran con «Reducir movimiento»,
// y las que no acaban nunca (fondo, latido) también con `--pruebas`.

extension View {
    /// Entra subiendo, desenfocado y algo pequeño; `orden` escalona la entrada (70 ms entre piezas).
    func aparece(_ orden: Int = 0) -> some View { modifier(Aparece(orden: orden)) }

    /// Se eleva al pasar el ratón: crece un poco y gana sombra.
    func seEleva() -> some View { modifier(SeEleva()) }
}

private struct Aparece: ViewModifier {
    let orden: Int
    @State private var dentro = false
    @Environment(\.accessibilityReduceMotion) private var reducir

    func body(content: Content) -> some View {
        let visible = dentro || reducir
        content
            .opacity(visible ? 1 : 0)
            .offset(y: visible ? 0 : 22)
            .scaleEffect(visible ? 1 : 0.96, anchor: .top)
            .blur(radius: visible ? 0 : 8)
            .onAppear {
                guard !reducir else { return }
                withAnimation(.spring(duration: 0.6, bounce: 0.25).delay(Double(min(orden, 12)) * 0.07)) { dentro = true }
            }
    }
}

private struct SeEleva: ViewModifier {
    @State private var encima = false
    @Environment(\.accessibilityReduceMotion) private var reducir

    func body(content: Content) -> some View {
        content
            .scaleEffect(encima && !reducir ? 1.03 : 1)
            .shadow(color: .black.opacity(encima ? 0.18 : 0), radius: encima ? 16 : 0, y: encima ? 8 : 0)
            .animation(.spring(duration: 0.35, bounce: 0.35), value: encima)
            .onHover { encima = $0 }
    }
}

/// Un número que cuenta desde 0 hasta su valor la primera vez que se ve, y después se mueve
/// de un valor a otro pasando por los de en medio.
struct Contador: View {
    let valor: Double
    var formato: (Double) -> String = { "\(Int($0.rounded()))" }
    @State private var mostrado: Double = 0
    @Environment(\.accessibilityReduceMotion) private var reducir

    var body: some View {
        CifraAnimable(valor: mostrado, formato: formato)
            .accessibilityLabel(formato(valor))
            .onAppear { ir(a: valor, duracion: 1.1) }
            .onChange(of: valor) { _, nuevo in ir(a: nuevo, duracion: 0.8) }
    }

    private func ir(a destino: Double, duracion: Double) {
        if reducir { mostrado = destino; return }
        withAnimation(.timingCurve(0.2, 0.8, 0.2, 1, duration: duracion)) { mostrado = destino }
    }
}

private struct CifraAnimable: View, @preconcurrency Animatable {
    var valor: Double
    let formato: (Double) -> String
    var animatableData: Double {
        get { valor }
        set { valor = newValue }
    }

    var body: some View { Text(formato(valor)).monospacedDigit() }
}

/// El símbolo del Wi-Fi que se llena barra a barra hasta la calidad de la señal.
struct BarrasWiFi: View {
    let dBm: Int
    var tamano: CGFloat = 56
    @State private var lleno: Double = 0
    @Environment(\.accessibilityReduceMotion) private var reducir

    private var objetivo: Double {
        switch CalidadSenal.de(dBm: dBm) {
        case .excelente: 1
        case .buena: 0.75
        case .regular: 0.5
        case .mala: 0.25
        }
    }

    var body: some View {
        Image(systemName: "wifi", variableValue: lleno)
            .font(.system(size: tamano, weight: .semibold))
            .foregroundStyle(.tint)
            .onAppear {
                if reducir { lleno = objetivo; return }
                lleno = 0
                withAnimation(.easeOut(duration: 1.2).delay(0.25)) { lleno = objetivo }
            }
            .accessibilityHidden(true)
    }
}

/// Un velocímetro: gira mientras mide y, al acabar, el arco se llena hasta lo que te llega
/// comparado con lo que pagas, con la cifra contando en el centro.
struct Velocimetro: View {
    let midiendo: Bool
    let bajadaMbps: Double?
    let tarifaMbps: Double
    var nivel: Nivel = .bien
    @State private var lleno: Double = 0
    @Environment(\.accessibilityReduceMotion) private var reducir

    private var objetivo: Double {
        guard let b = bajadaMbps, tarifaMbps > 0 else { return 0 }
        return min(b / tarifaMbps, 1)
    }

    var body: some View {
        ZStack {
            Circle().trim(from: 0.12, to: 0.88)
                .stroke(.quaternary, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                .rotationEffect(.degrees(90))
            if midiendo && !(reducir || Movimiento.sinBucles) {
                Circle().trim(from: 0, to: 0.22)
                    .stroke(AngularGradient(colors: [.clear, .accentColor], center: .center), style: StrokeStyle(lineWidth: 14, lineCap: .round))
                    .phaseAnimator([0.0, 360.0]) { c, giro in c.rotationEffect(.degrees(giro)) }
                        animation: { giro in giro == 0 ? nil : .linear(duration: 1.1) }
            } else {
                Circle().trim(from: 0.12, to: 0.12 + 0.76 * lleno)
                    .stroke(AngularGradient(colors: [nivel.color.opacity(0.6), nivel.color], center: .center, startAngle: .degrees(0), endAngle: .degrees(300)),
                            style: StrokeStyle(lineWidth: 14, lineCap: .round))
                    .rotationEffect(.degrees(90))
                    .shadow(color: nivel.color.opacity(0.5), radius: 8)
            }
            VStack(spacing: 0) {
                if let b = bajadaMbps, !midiendo {
                    Contador(valor: b).font(.system(size: 38, weight: .bold, design: .rounded))
                    Text("Mb/s de bajada").font(.caption).foregroundStyle(.secondary)
                } else {
                    Image(systemName: "speedometer").font(.system(size: 30)).foregroundStyle(.secondary)
                    Text(midiendo ? "Midiendo…" : "Sin medir").font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .frame(width: 180, height: 180)
        .onAppear { llenar() }
        .onChange(of: bajadaMbps) { _, _ in lleno = 0; llenar() }
        .accessibilityElement(children: .combine)
    }

    private func llenar() {
        if reducir { lleno = objetivo; return }
        withAnimation(.spring(duration: 1.2, bounce: 0.2).delay(0.15)) { lleno = objetivo }
    }
}

/// Fondo de color que se mueve despacio: tres manchas (el color del semáforo, el morado del
/// icono y el acento) que derivan por la ventana. Quieto con «Reducir movimiento» y en pruebas.
struct FondoVivo: View {
    let nivel: Nivel
    @Environment(\.colorScheme) private var esquema
    @Environment(\.accessibilityReduceMotion) private var reducir

    static let morado = Color(red: 0.455, green: 0.298, blue: 0.784) // #744CC8, el del icono

    var body: some View {
        if reducir || Movimiento.sinBucles {
            manchas(t: 0)
        } else {
            TimelineView(.animation(minimumInterval: 1 / 30)) { contexto in
                manchas(t: contexto.date.timeIntervalSinceReferenceDate)
            }
        }
    }

    private func manchas(t: Double) -> some View {
        let fuerza = esquema == .dark ? 0.42 : 0.26
        return GeometryReader { g in
            let w = g.size.width, h = g.size.height
            ZStack {
                Color(nsColor: .windowBackgroundColor)
                mancha(nivel.color.opacity(fuerza), radio: 0.55 * max(w, h),
                       en: CGPoint(x: w * (0.2 + 0.12 * sin(t / 7)), y: h * (0.15 + 0.1 * cos(t / 9))))
                mancha(Self.morado.opacity(fuerza * 1.1), radio: 0.6 * max(w, h),
                       en: CGPoint(x: w * (0.85 + 0.1 * cos(t / 8)), y: h * (0.85 + 0.12 * sin(t / 6))))
                mancha(Color.accentColor.opacity(fuerza * 0.7), radio: 0.4 * max(w, h),
                       en: CGPoint(x: w * (0.6 + 0.2 * sin(t / 11)), y: h * (0.45 + 0.2 * cos(t / 13))))
            }
            .animation(.easeInOut(duration: 0.8), value: nivel)
        }
        .ignoresSafeArea()
    }

    private func mancha(_ color: Color, radio: CGFloat, en punto: CGPoint) -> some View {
        Circle()
            .fill(RadialGradient(colors: [color, .clear], center: .center, startRadius: 0, endRadius: radio))
            .frame(width: radio * 2, height: radio * 2)
            .position(punto)
            .blendMode(esquema == .dark ? .plusLighter : .normal)
    }
}
