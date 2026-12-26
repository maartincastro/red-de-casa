import RedKit
import SwiftUI

struct VistaInicio: View {
    @Environment(EstadoApp.self) private var estado
    @Binding var seccion: Seccion?

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Encabezado(titulo: "Tu red, en claro", subtitulo: "Lo que pasa por tu router, explicado para cualquiera.")
            if estado.revisando && estado.wifi == nil {
                ProgressView("Revisando tu red…")
            } else {
                TarjetaVeredicto(veredicto: estado.resumen, grande: true, identificador: "semaforo")
            }
            if let error = estado.error {
                Label(error, systemImage: "exclamationmark.bubble").foregroundStyle(.orange)
            }
            Grid(horizontalSpacing: 12, verticalSpacing: 12) {
                GridRow {
                    atajo(.aparatos, valor: "\(estado.aparatos.count)", texto: "aparatos conectados")
                    atajo(.seguridad, valor: estado.informeSeguridad.map { "\($0.nota)/10" } ?? "—", texto: "nota de seguridad")
                }
                GridRow {
                    atajo(.velocidad, valor: estado.velocidad.map { "\(Int($0.bajadaMbps)) Mb/s" } ?? "Medir", texto: "de bajada")
                    atajo(.wifi, valor: estado.wifi.map { "\($0.senalDBm) dBm" } ?? "—", texto: "señal Wi-Fi")
                }
            }
        }
    }

    private func atajo(_ s: Seccion, valor: String, texto: String) -> some View {
        Button { seccion = s } label: {
            VStack(alignment: .leading, spacing: 4) {
                Label(s.titulo, systemImage: s.simbolo).font(.caption).foregroundStyle(.secondary)
                Text(valor).font(.title2.bold())
                Text(texto).font(.caption).foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("atajo-\(s.rawValue)")
    }
}

struct VistaAparatos: View {
    @Environment(EstadoApp.self) private var estado
    @State private var detalles = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Encabezado(titulo: "Quién está en casa", subtitulo: estado.hayRouter
                ? "Lo que el router dice que está conectado ahora."
                : "Lo que tu Mac ha visto en la red hace poco. Conecta tu router en «Mi router» para verlo todo.")
            Toggle("Ver detalles técnicos (IP y MAC)", isOn: $detalles).toggleStyle(.switch)
            ForEach(estado.aparatos) { a in
                let id = Fabricantes.identificar(mac: a.mac, nombreDeRed: a.nombreDeRed, conexion: a.conexion)
                HStack(spacing: 14) {
                    Image(systemName: id.tipo.simbolo).font(.title2).frame(width: 36)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(id.nombre).font(.headline)
                        HStack(spacing: 6) {
                            if let n = a.nombreDeRed, n != id.nombre { Text("Se llama «\(n)»") }
                            Text(a.conexion.descripcion)
                            if id.macPrivada { Text("· dirección privada") }
                        }
                        .font(.caption).foregroundStyle(.secondary)
                        if detalles {
                            Text("\(a.ip ?? "sin IP") · \(a.mac)").font(.caption.monospaced()).foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                }
                .padding(10)
                .background(.quaternary.opacity(0.4), in: RoundedRectangle(cornerRadius: 10))
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("aparato")
            }
            if estado.aparatos.isEmpty && !estado.revisando {
                Text("Aún no he visto ningún aparato. Pulsa «Revisar».").foregroundStyle(.secondary)
            }
            HStack { Text("¿Qué es una"); Termino(palabra: "MAC"); Text("?") }.font(.caption)
        }
    }
}

struct VistaSeguridad: View {
    @Environment(EstadoApp.self) private var estado

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Encabezado(titulo: "¿Estoy seguro?", subtitulo: "Reviso tu router como lo haría un técnico, y te lo cuento sin jerga.")
            if let informe = estado.informeSeguridad {
                TarjetaVeredicto(veredicto: informe.resumen, grande: true, identificador: "seguridad-resumen")
                ForEach(informe.hallazgos) { TarjetaVeredicto(veredicto: $0) }
                HStack { Termino(palabra: "UPnP"); Termino(palabra: "DMZ"); Termino(palabra: "WPA2") }.font(.caption)
            } else {
                Text("Para revisar la seguridad necesito entrar en tu router. Hazlo en «Mi router».")
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("seguridad-sin-router")
            }
        }
    }
}

struct VistaVelocidad: View {
    @Environment(EstadoApp.self) private var estado

    var body: some View {
        @Bindable var estado = estado
        VStack(alignment: .leading, spacing: 14) {
            Encabezado(titulo: "¿Me dan lo que pago?", subtitulo: "Una prueba de velocidad comparada con tu tarifa.")
            HStack {
                Text("Tengo contratados")
                TextField("1000", value: $estado.tarifaMbps, format: .number)
                    .frame(width: 80)
                    .accessibilityIdentifier("campo-tarifa")
                Termino(palabra: "Mb/s")
            }
            Button {
                Task { await estado.medirVelocidad() }
            } label: {
                Label(estado.midiendo ? "Midiendo… (unos 20 segundos)" : "Medir ahora", systemImage: "speedometer")
            }
            .controlSize(.large)
            .disabled(estado.midiendo)
            .accessibilityIdentifier("boton-medir")
            if let m = estado.velocidad, let v = estado.veredictoVelocidad {
                TarjetaVeredicto(veredicto: v, grande: true, identificador: "velocidad")
                Text("Bajada \(Int(m.bajadaMbps)) Mb/s · Subida \(Int(m.subidaMbps)) Mb/s · \(m.porCable ? "por cable" : "por Wi-Fi")")
                    .foregroundStyle(.secondary)
                if let l = m.latenciaMs { TarjetaVeredicto(veredicto: Diagnostico.latencia(l)) }
            }
        }
    }
}

struct VistaWiFi: View {
    @Environment(EstadoApp.self) private var estado

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Encabezado(titulo: "Mi Wi-Fi", subtitulo: "Cómo le llega el Wi-Fi a este Mac ahora mismo.")
            if let w = estado.wifi, let v = estado.veredictoWiFi {
                TarjetaVeredicto(veredicto: v, grande: true, identificador: "wifi")
                Grid(alignment: .leading, horizontalSpacing: 24, verticalSpacing: 8) {
                    GridRow { Termino(palabra: "dBm"); Text("\(w.senalDBm) dBm (ruido \(w.ruidoDBm) dBm)") }
                    GridRow { Termino(palabra: "canal"); Text("\(w.canal), \(w.anchoMHz) MHz") }
                    GridRow { Termino(palabra: w.banda == .ghz24 ? "2,4 GHz" : "5 GHz"); Text(w.banda.rawValue) }
                    if let e = w.velocidadEnlaceMbps {
                        GridRow { Text("Enlace ahora"); Text("\(Int(e)) Mb/s (cambia cada segundo)") }
                    }
                }
            } else {
                Text("Este Mac no está conectado por Wi-Fi.").foregroundStyle(.secondary)
            }
        }
    }
}

struct VistaRouter: View {
    @Environment(EstadoApp.self) private var estado
    @State private var contrasena = ""
    @State private var guardada = false

    var body: some View {
        @Bindable var estado = estado
        VStack(alignment: .leading, spacing: 14) {
            Encabezado(titulo: "Mi router", subtitulo: "Con el usuario y la contraseña del panel del router veo mucho más: todos los aparatos y la seguridad.")
            Form {
                TextField("Dirección", text: $estado.direccionRouter)
                TextField("Usuario (en los de Digi suele ser «user»)", text: $estado.usuarioRouter)
                SecureField("Contraseña del panel (no la del Wi-Fi)", text: $contrasena)
            }
            .disabled(estado.esDemo)
            HStack {
                Button("Guardar y revisar") {
                    estado.guardarContrasena(contrasena)
                    contrasena = ""
                    guardada = true
                    Task { await estado.revisar() }
                }
                .disabled(estado.esDemo || contrasena.isEmpty || estado.usuarioRouter.isEmpty)
                if guardada { Label("Guardada en el llavero", systemImage: "key.fill").foregroundStyle(.green) }
            }
            Text("La contraseña se guarda en el llavero de tu Mac y solo se envía a tu router. Ahora mismo sé leer el ZTE H3600 de Digi; otros modelos llegarán.")
                .font(.caption).foregroundStyle(.secondary)
        }
    }
}

struct VistaBarraMenu: View {
    @Environment(EstadoApp.self) private var estado

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            TarjetaVeredicto(veredicto: estado.resumen)
            Text("\(estado.aparatos.count) aparatos conectados").font(.caption)
            Button("Revisar ahora") { Task { await estado.revisar() } }
        }
        .padding()
        .frame(width: 340)
    }
}
