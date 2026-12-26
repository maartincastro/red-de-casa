import AppKit
import RedKit

/// Modo recorrido: con `--demo --recorrido` la app se coloca en la esquina de arriba a la
/// izquierda, pasa sola por sus pantallas y se cierra. La CI lo graba con `screencapture`
/// para el vídeo del portfolio. Solo existe junto a `--demo`: nunca enseña una red real.
@MainActor
enum Recorrido {
    static let activo = CommandLine.arguments.contains("--demo") && CommandLine.arguments.contains("--recorrido")

    /// Tamaño fijo de la ventana mientras se graba (puntos), justo debajo de la barra de menús.
    static let tamano = NSSize(width: 1024, height: 700)

    static func hacer(ir: @escaping (Seccion) -> Void, estado: EstadoApp) async {
        guard activo else { return }
        for _ in 0..<30 where !colocarVentana() { try? await Task.sleep(for: .milliseconds(100)) }
        while estado.revisando { try? await Task.sleep(for: .milliseconds(100)) }
        let pasos: [(Seccion, Double)] = [(.inicio, 3.2), (.aparatos, 3.0), (.velocidad, 0.8)]
        for (seccion, segundos) in pasos {
            ir(seccion)
            try? await Task.sleep(for: .seconds(segundos))
        }
        await estado.medirVelocidad()
        try? await Task.sleep(for: .seconds(3.0))
        for (seccion, segundos) in [(Seccion.seguridad, 2.8), (.wifi, 2.6), (.inicio, 2.0)] {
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
