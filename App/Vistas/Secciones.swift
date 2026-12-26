import AppKit
import RedKit
import SwiftUI

struct VistaInicio: View {
    @Environment(EstadoApp.self) private var estado
    @Binding var seccion: Seccion?

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Encabezado(titulo: "Tu red, en claro", subtitulo: "Lo que pasa por tu router, explicado para cualquiera.")
                .aparece(0)
            if estado.revisando && estado.wifi == nil {
                ProgressView("Revisando tu red…")
            } else {
                TarjetaVeredicto(veredicto: estado.resumen, grande: true, identificador: "semaforo")
                    .aparece(1)
            }
            if let error = estado.error {
                Label(error, systemImage: "exclamationmark.bubble").foregroundStyle(.orange)
            }
            GrupoCristal(separacion: 12) {
                Grid(horizontalSpacing: 12, verticalSpacing: 12) {
                    GridRow {
                        atajo(.aparatos, orden: 2, numero: Double(estado.aparatos.count), texto: "aparatos conectados")
                        atajo(.seguridad, orden: 3, numero: estado.informeSeguridad.map { Double($0.nota) }, sufijo: "/10", texto: "nota de seguridad")
                    }
                    GridRow {
                        atajo(.velocidad, orden: 4, numero: estado.velocidad?.bajadaMbps, sufijo: " Mb/s", vacio: "Medir", texto: "de bajada")
                        atajo(.wifi, orden: 5, numero: estado.wifi.map { Double($0.senalDBm) }, sufijo: " dBm", texto: "señal Wi-Fi")
                    }
                }
            }
        }
    }

    private func atajo(_ s: Seccion, orden: Int, numero: Double?, sufijo: String = "", vacio: String = "—", texto: String) -> some View {
        Button { seccion = s } label: {
            VStack(alignment: .leading, spacing: 4) {
                Label(s.titulo, systemImage: s.simbolo).font(.caption).foregroundStyle(.secondary)
                Group {
                    if let numero {
                        Contador(valor: numero) { "\(Int($0.rounded()))\(sufijo)" }
                    } else {
                        Text(vacio)
                    }
                }
                .font(.title2.bold())
                Text(texto).font(.caption).foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .contentShape(Rectangle())
            .cristal(radio: 16, interactivo: true)
        }
        .buttonStyle(.plain)
        .seEleva()
        .aparece(orden)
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
                .aparece(0)
            Toggle("Ver detalles técnicos (IP y MAC)", isOn: $detalles).toggleStyle(.switch)
            ForEach(Array(estado.aparatos.enumerated()), id: \.element.id) { indice, a in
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
                .cristal(radio: 12)
                .seEleva()
                .aparece(indice + 1)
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
                .aparece(0)
            if let informe = estado.informeSeguridad {
                TarjetaVeredicto(veredicto: informe.resumen, grande: true, identificador: "seguridad-resumen")
                    .aparece(1)
                ForEach(Array(informe.hallazgos.enumerated()), id: \.element.id) { i, h in
                    TarjetaVeredicto(veredicto: h).seEleva().aparece(i + 2)
                }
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
    @Environment(\.accessibilityReduceMotion) private var reducir

    var body: some View {
        @Bindable var estado = estado
        VStack(alignment: .leading, spacing: 14) {
            Encabezado(titulo: "¿Me dan lo que pago?", subtitulo: "Una prueba de velocidad comparada con tu tarifa.")
                .aparece(0)
            Velocimetro(midiendo: estado.midiendo, bajadaMbps: estado.velocidad?.bajadaMbps,
                        tarifaMbps: estado.tarifaMbps, nivel: estado.veredictoVelocidad?.nivel ?? .bien)
                .frame(maxWidth: .infinity)
                .aparece(1)
            HStack {
                Text("Tengo contratados")
                TextField("1000", value: $estado.tarifaMbps, format: .number)
                    .frame(width: 80)
                    .accessibilityIdentifier("campo-tarifa")
                Termino(palabra: "Mb/s")
            }
            Button {
                guard !estado.midiendo else { return }
                Task { await estado.medirVelocidad() }
            } label: {
                Label(estado.midiendo ? "Midiendo… (unos 20 segundos)" : "Medir ahora", systemImage: "speedometer")
                    .modifier(GiraMientras(activo: estado.midiendo))
            }
            .botonPrincipal()
            .controlSize(.large)
            // Sin .disabled: el cristal destacado apagado se queda en blanco y no se lee «Midiendo…».
            .accessibilityValue(estado.midiendo ? "midiendo" : "")
            .accessibilityIdentifier("boton-medir")
            if let m = estado.velocidad, let v = estado.veredictoVelocidad {
                Group {
                    TarjetaVeredicto(veredicto: v, grande: true, identificador: "velocidad")
                    Text("Bajada \(Int(m.bajadaMbps)) Mb/s · Subida \(Int(m.subidaMbps)) Mb/s · \(m.porCable ? "por cable" : "por Wi-Fi")")
                        .foregroundStyle(.secondary)
                        .contentTransition(.numericText())
                    if let l = m.latenciaMs { TarjetaVeredicto(veredicto: Diagnostico.latencia(l)) }
                }
                .transition(reducir ? .opacity : .scale(scale: 0.96, anchor: .top).combined(with: .opacity))
            }
        }
        .animation(Movimiento.animacion(Movimiento.muelleVivo, reducir: reducir), value: estado.velocidad?.fecha)
    }
}

struct VistaWiFi: View {
    @Environment(EstadoApp.self) private var estado

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                Encabezado(titulo: "Mi Wi-Fi", subtitulo: "Cómo le llega el Wi-Fi a este Mac ahora mismo.")
                Spacer()
                if let w = estado.wifi { BarrasWiFi(dBm: w.senalDBm) }
            }
            .aparece(0)
            if let w = estado.wifi, let v = estado.veredictoWiFi {
                TarjetaVeredicto(veredicto: v, grande: true, identificador: "wifi")
                    .aparece(1)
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
    @Environment(\.openWindow) private var abrirVentana
    @Environment(\.accessibilityReduceMotion) private var reducir
    @State private var aparecido = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Semaforo(nivel: estado.resumen.nivel, tamano: 34)
                VStack(alignment: .leading, spacing: 2) {
                    Text(estado.resumen.titulo).font(.headline)
                        .accessibilityIdentifier("barra-semaforo")
                    Text(estado.revisando ? "Revisando…" : "Revisada hace un momento")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            GrupoCristal(separacion: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Quién está en casa · \(estado.aparatos.count)")
                        .font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                        .padding(.horizontal, 6).padding(.bottom, 2)
                    ForEach(Array(estado.aparatos.prefix(8).enumerated()), id: \.element.id) { indice, a in
                        let id = Fabricantes.identificar(mac: a.mac, nombreDeRed: a.nombreDeRed, conexion: a.conexion)
                        HStack(spacing: 8) {
                            Image(systemName: id.tipo.simbolo).frame(width: 22).foregroundStyle(.tint)
                            Text(id.nombre).lineLimit(1)
                            Spacer(minLength: 4)
                            Text(a.conexion.descripcion).font(.caption).foregroundStyle(.secondary)
                        }
                        .padding(.horizontal, 6).padding(.vertical, 4)
                        .entraEnFila(indice, aparecido: aparecido, reducir: reducir)
                    }
                }
                .padding(8)
                .cristal(radio: 14, tipo: .claro)
                HStack(spacing: 8) {
                    bloque("Seguridad", estado.informeSeguridad.map { "\($0.nota)/10" } ?? "—")
                    bloque("Señal Wi-Fi", estado.wifi.map { CalidadSenal.de(dBm: $0.senalDBm).nombre.capitalized } ?? "—")
                }
            }
            HStack {
                Button("Revisar ahora") { Task { await estado.revisar() } }
                    .botonCristal()
                Spacer()
                Button("Abrir la ventana") {
                    abrirVentana(id: "principal")
                    NSApp.activate()
                }
                .botonPrincipal()
            }
        }
        .padding(14)
        .frame(width: 340)
        .onAppear { aparecido = true }
        .onDisappear { aparecido = false }
    }

    private func bloque(_ titulo: String, _ valor: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(titulo).font(.caption).foregroundStyle(.secondary)
            Text(valor).font(.title3.bold()).contentTransition(.numericText())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .cristal(radio: 14, tipo: .claro)
    }
}
