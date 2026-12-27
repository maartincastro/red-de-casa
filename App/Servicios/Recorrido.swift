import AppKit
import RedKit

/// Modo recorrido: con `--demo --recorrido` la app se coloca en la esquina de arriba a la
/// izquierda, pasa sola una vez por sus seis pestañas, con la barra lateral abierta, y se cierra. La CI lo graba con `screencapture`
/// para el vídeo del portfolio. Solo existe junto a `--demo`: nunca enseña una red real.
@MainActor
enum Recorrido {
    static let activo = CommandLine.arguments.contains("--demo") && CommandLine.arguments.contains("--recorrido")

    /// Tamaño fijo de la ventana mientras se graba (puntos), justo debajo de la barra de menús.
    static let tamano = NSSize(width: 1024, height: 640)  // 16:10, como la tarjeta de mrtin.dev

    static func hacer(ir: @escaping (Seccion) -> Void, estado: EstadoApp) async {
        guard activo else { return }
        for _ in 0..<30 where !colocarVentana() { try? await Task.sleep(for: .milliseconds(100)) }
        while estado.revisando { try? await Task.sleep(for: .milliseconds(100)) }
        // Una sola pasada por las seis pestañas, en el orden de la barra lateral, y se queda en la última.
        for (seccion, segundos) in [(Seccion.inicio, 2.4), (.aparatos, 2.2), (.seguridad, 2.2), (.velocidad, 0.6)] {
            ir(seccion)
            try? await Task.sleep(for: .seconds(segundos))
        }
        await estado.medirVelocidad()
        try? await Task.sleep(for: .seconds(1.8))
        for (seccion, segundos) in [(Seccion.wifi, 2.2), (.ajustes, 3.0)] {
            ir(seccion)
            try? await Task.sleep(for: .seconds(segundos))
        }
        NSApp.terminate(nil)
    }

    /// Coloca la ventana y la pone por encima de todo, para que nada la tape mientras se graba.
    @discardableResult
    private static func colocarVentana() -> Bool {
        guard let pantalla = NSScreen.main?.visibleFrame,
              let ventana = NSApp.windows.first(where: { $0.isVisible && $0.canBecomeMain }) else { return false }
        ventana.setFrame(NSRect(x: pantalla.minX, y: pantalla.maxY - tamano.height, width: tamano.width, height: tamano.height), display: true)
        ventana.level = .floating
        NSApp.activate()
        ventana.makeKeyAndOrderFront(nil)
        ventana.orderFrontRegardless()
        // Aparta el puntero a la esquina de abajo a la derecha para que no salga en el vídeo.
        if let total = NSScreen.main?.frame { CGWarpMouseCursorPosition(CGPoint(x: total.maxX - 4, y: total.maxY - 4)) }
        return true
    }
}
