import Foundation

/// Las respuestas del panel de los ZTE (H3600 y familia) son XML con esta forma:
///
/// ```xml
/// <ajax_response_xml_root>
///   <IF_ERRORSTR>SUCC</IF_ERRORSTR>
///   <OBJ_ACCESSDEV_ID>
///     <Instance><ParaName>HostName</ParaName><ParaValue>tele</ParaValue>…</Instance>
///   </OBJ_ACCESSDEV_ID>
/// </ajax_response_xml_root>
/// ```
///
/// Cada `Instance` es una lista de pares nombre/valor.
public struct RespuestaZTE: Equatable, Sendable {
    public let estado: String?
    /// Objeto (`OBJ_…`) → instancias, cada una un diccionario nombre → valor.
    public let objetos: [String: [[String: String]]]
    /// Si la raíz trae texto suelto (la del token de inicio de sesión), aquí va.
    public let texto: String

    public func instancias(_ objeto: String) -> [[String: String]] { objetos[objeto] ?? [] }

    public var sesionCaducada: Bool { estado == "SessionTimeout" }
}

public enum ErrorZTE: Error, Equatable {
    case xmlInvalido
    case sesionCaducada
    case credencialesIncorrectas(String)
    case bloqueado(segundos: Int)
    case respuestaInesperada(String)
}

final class LectorXMLZTE: NSObject, XMLParserDelegate {
    private var pila: [String] = []
    private var objetoActual: String?
    private var instanciaActual: [String: String]?
    private var nombrePendiente: String?
    private var textoActual = ""
    private(set) var estado: String?
    private(set) var objetos: [String: [[String: String]]] = [:]
    private(set) var textoRaiz = ""

    static func leer(_ datos: Data) throws -> RespuestaZTE {
        let lector = LectorXMLZTE()
        let parser = XMLParser(data: datos)
        parser.delegate = lector
        guard parser.parse() else { throw ErrorZTE.xmlInvalido }
        return RespuestaZTE(estado: lector.estado, objetos: lector.objetos, texto: lector.textoRaiz.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    func parser(_ parser: XMLParser, didStartElement nombre: String, namespaceURI: String?, qualifiedName: String?, attributes: [String: String] = [:]) {
        pila.append(nombre)
        textoActual = ""
        if nombre.hasPrefix("OBJ_"), pila.count == 2 {
            objetoActual = nombre
            objetos[nombre, default: []] = objetos[nombre] ?? []
        } else if nombre == "Instance", objetoActual != nil {
            instanciaActual = [:]
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        textoActual += string
        if pila.count == 1 { textoRaiz += string }
    }

    func parser(_ parser: XMLParser, didEndElement nombre: String, namespaceURI: String?, qualifiedName: String?) {
        defer { pila.removeLast() }
        switch nombre {
        case "IF_ERRORSTR": estado = textoActual
        case "ParaName": nombrePendiente = textoActual
        case "ParaValue":
            if let clave = nombrePendiente { instanciaActual?[clave] = textoActual }
            nombrePendiente = nil
        case "Instance":
            if let objeto = objetoActual, let instancia = instanciaActual { objetos[objeto, default: []].append(instancia) }
            instanciaActual = nil
        default:
            if nombre == objetoActual { objetoActual = nil }
        }
    }
}
