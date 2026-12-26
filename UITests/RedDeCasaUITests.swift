import XCTest

/// Pruebas de punta a punta: abren la app de verdad en modo demostración y la usan como una persona.
final class RedDeCasaUITests: XCTestCase {
    var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        // --pruebas: sin animaciones que no acaban (XCUITest espera a que la app esté quieta).
        // -ApplePersistenceIgnoreState: que macOS no restaure un estado sin ventanas.
        app.launchArguments = ["--demo", "--pruebas", "-ApplePersistenceIgnoreState", "YES"]
        app.launch()
    }

    override func tearDown() {
        app.terminate()
    }

    private func ir(a seccion: String) {
        let fila = app.descendants(matching: .any)["seccion-\(seccion)"].firstMatch
        XCTAssertTrue(fila.waitForExistence(timeout: 5), "no encuentro la sección \(seccion)")
        fila.click()
    }

    private func texto(_ id: String) -> XCUIElement {
        app.staticTexts[id].firstMatch
    }

    func testPortadaDiceQueLaRedEstaBienYAvisaDeLaDemo() {
        let semaforo = texto("semaforo-titulo")
        XCTAssertTrue(semaforo.waitForExistence(timeout: 10))
        XCTAssertEqual(semaforo.value as? String ?? semaforo.label, "Tu red está bien")
        XCTAssertTrue(app.descendants(matching: .any)["aviso-demo"].exists, "en la demo siempre se avisa de que los datos son inventados")
    }

    func testQuienEstaEnCasaEnseñaLosSeisAparatosConNombresNormales() {
        ir(a: "aparatos")
        let aparatos = app.descendants(matching: .any).matching(identifier: "aparato")
        XCTAssertTrue(aparatos.firstMatch.waitForExistence(timeout: 5))
        XCTAssertEqual(aparatos.count, 6)
        XCTAssertTrue(app.staticTexts["Cámara TP-Link"].exists)
        XCTAssertTrue(app.staticTexts["PlayStation"].exists)
        XCTAssertFalse(app.staticTexts.containing(NSPredicate(format: "label CONTAINS '98:03:8E'")).firstMatch.exists, "la MAC no se ve hasta pedir detalles")
    }

    func testSeguridadDaLaNotaYExplicaElWPA2() {
        ir(a: "seguridad")
        let resumen = texto("seguridad-resumen-titulo")
        XCTAssertTrue(resumen.waitForExistence(timeout: 5))
        XCTAssertTrue((resumen.value as? String ?? resumen.label).contains("10/10"))
        XCTAssertTrue(app.staticTexts["La red de 5 GHz usa WPA2, que es seguro"].exists)
    }

    func testMedirVelocidadCambiaElSemaforoYNoCulpaALaCompania() {
        ir(a: "velocidad")
        app.buttons["boton-medir"].firstMatch.click()
        let veredicto = texto("velocidad-titulo")
        XCTAssertTrue(veredicto.waitForExistence(timeout: 10))
        let frase = veredicto.value as? String ?? veredicto.label
        XCTAssertEqual(frase, "Por Wi-Fi te llega bastante menos de lo que pagas")

        ir(a: "inicio")
        let semaforo = texto("semaforo-titulo")
        XCTAssertTrue(semaforo.waitForExistence(timeout: 5))
        XCTAssertEqual(semaforo.value as? String ?? semaforo.label, frase, "la portada recoge lo peor que se sabe")
    }
}

/// La misma app en modo oscuro: se abre con `--oscuro` desde el principio.
final class RedDeCasaOscuroUITests: XCTestCase {
    var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["--demo", "--pruebas", "--oscuro", "-ApplePersistenceIgnoreState", "YES"]
        app.launch()
    }

    override func tearDown() {
        app.terminate()
    }

    func testEnModoOscuroTambienSeLeeYSeUsa() {
        let semaforo = app.staticTexts["semaforo-titulo"].firstMatch
        XCTAssertTrue(semaforo.waitForExistence(timeout: 10))
        XCTAssertEqual(semaforo.value as? String ?? semaforo.label, "Tu red está bien")
        let fila = app.descendants(matching: .any)["seccion-aparatos"].firstMatch
        XCTAssertTrue(fila.waitForExistence(timeout: 5))
        fila.click()
        XCTAssertTrue(app.descendants(matching: .any).matching(identifier: "aparato").firstMatch.waitForExistence(timeout: 5))
    }
}
