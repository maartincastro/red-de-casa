import Foundation
import Observation
import RedKit

@MainActor
@Observable
final class EstadoApp {
    let esDemo: Bool
    private let fuente: FuenteDatos

    var wifi: EstadoWiFi?
    var aparatos: [Aparato] = []
    var configuracion: ConfiguracionRouter?
    var velocidad: MedicionVelocidad?
    var revisando = false
    var midiendo = false
    var error: String?

    /// Lo que la persona dice que paga, en Mb/s. 0 = no lo ha dicho.
    var tarifaMbps: Double {
        didSet { if !esDemo { UserDefaults.standard.set(tarifaMbps, forKey: "tarifaMbps") } }
    }
    var usuarioRouter: String {
        didSet { if !esDemo { UserDefaults.standard.set(usuarioRouter, forKey: "usuarioRouter") } }
    }
    var direccionRouter: String {
        didSet { if !esDemo { UserDefaults.standard.set(direccionRouter, forKey: "direccionRouter") } }
    }

    init(demo: Bool) {
        esDemo = demo
        fuente = demo ? FuenteDemo() : FuenteMac()
        let ajustes = UserDefaults.standard
        tarifaMbps = demo ? Demo.tarifaMbps : ajustes.double(forKey: "tarifaMbps")
        usuarioRouter = demo ? "user" : (ajustes.string(forKey: "usuarioRouter") ?? "")
        direccionRouter = demo ? "http://192.168.1.1" : (ajustes.string(forKey: "direccionRouter") ?? "http://192.168.1.1")
    }

    var hayRouter: Bool { esDemo || (!usuarioRouter.isEmpty && Llavero.leer(cuenta: usuarioRouter) != nil) }

    private var credenciales: CredencialesRouter? {
        if esDemo { return CredencialesRouter(direccion: URL(string: direccionRouter)!, usuario: "demo", contrasena: "demo") }
        guard let url = URL(string: direccionRouter), !usuarioRouter.isEmpty, let clave = Llavero.leer(cuenta: usuarioRouter) else { return nil }
        return CredencialesRouter(direccion: url, usuario: usuarioRouter, contrasena: clave)
    }

    func guardarContrasena(_ contrasena: String) {
        guard !esDemo, !usuarioRouter.isEmpty else { return }
        Llavero.guardar(contrasena, cuenta: usuarioRouter)
    }

    // MARK: - Lo que se le cuenta a la persona

    var veredictoWiFi: Veredicto? { wifi.map(Diagnostico.wifi) }
    var veredictoVelocidad: Veredicto? { velocidad.map { Diagnostico.velocidad($0, tarifaMbps: tarifaMbps > 0 ? tarifaMbps : nil) } }
    var informeSeguridad: InformeSeguridad? { configuracion.map { Seguridad.evaluar($0) } }

    var resumen: Veredicto {
        Diagnostico.resumen([veredictoWiFi, veredictoVelocidad, informeSeguridad?.resumen].compactMap { $0 })
    }

    // MARK: - Acciones

    func revisar() async {
        revisando = true
        error = nil
        defer { revisando = false }
        wifi = await fuente.wifi()
        let cred = credenciales
        do {
            aparatos = try await fuente.aparatos(router: cred)
            if let cred { configuracion = try await fuente.configuracionRouter(cred) }
        } catch {
            self.error = "No he podido leer el router: \(error.localizedDescription)"
        }
    }

    func medirVelocidad() async {
        midiendo = true
        defer { midiendo = false }
        do {
            velocidad = try await fuente.medirVelocidad()
        } catch {
            self.error = "La prueba de velocidad ha fallado: \(error.localizedDescription)"
        }
    }
}
