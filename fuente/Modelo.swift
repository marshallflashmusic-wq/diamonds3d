import SwiftUI
import UIKit
import WebKit
import GameController
import AVFoundation

@MainActor
final class Modelo: NSObject, ObservableObject, WKScriptMessageHandler, WKNavigationDelegate {
    static let uno = Modelo()

    @Published var enTele = false
    @Published var pantallas = 1
    @Published var modos: [String] = []
    @Published var modoTele = "—"
    @Published var pagina = "—"
    @Published var fps = 0
    @Published var minFps = 0
    @Published var mandos: [String] = []
    @Published var pulsados = "—"
    @Published var caidas = 0
    @Published var aviso = ""
    @Published var aqui = false
    @Published var punto = "—"
    @Published var fallo = ""
    @Published var pasos: [String] = []

    var pide1080: (() -> Void)?
    weak var tele: PantallaJuego?
    var conCartel = true
    private var pintando = 0
    private let salida = Date()

    var textoCartel: String {
        var l: [String] = []
        l.append("DIAMONDS 3D · versión \(VERSION)")
        l.append("La tele funciona: \(modoTele)")
        l.append("Cargando el juego…")
        l.append(punto)
        if !fallo.isEmpty { l.append(fallo) }
        if !aviso.isEmpty { l.append(aviso) }
        return l.joined(separator: "\n")
    }

    func apunta(_ t: String) {
        pasos.append("\(Int(Date().timeIntervalSince(salida))) s: \(t)")
        if pasos.count > 14 { pasos.removeFirst() }
    }

    func carga() {
        guard !cargado else { return }
        cargado = true
        web.load(URLRequest(url: JUEGO))
    }

    func cambiaSitio() {
        if aqui { aqui = false; apunta("el juego vuelve a la tele"); tele?.coge() } else { aqui = true; apunta("el juego, en el iPad"); carga() }
    }

    /// Si el iPad enseña la tele a la app pero no le da su ventana, se le pone una a la antigua
    private var vieja: UIWindow?
    func aLaAntigua() {
        guard UIScreen.screens.count > 1, let p = UIScreen.screens.last else { apunta("el iPad no enseña ninguna tele a la app"); return }
        let v = UIWindow(frame: p.bounds)
        v.screen = p
        v.rootViewController = PantallaJuego()
        v.isHidden = false
        vieja = v
        apunta("ventana puesta a la antigua")
        entraTele(modos: p.availableModes.map { "\(Int($0.size.width))×\(Int($0.size.height))" }, pantalla: p)
    }

    /// Por si el sistema crea la ventana de la tele y no avisa: se quedaría en negro para siempre
    private let rescate = TeleEscena()
    private func buscaTele() {
        let teles = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.filter { $0.session.role != .windowApplication }
        if !enTele, let t = teles.first {
            apunta("encuentra la ventana de la tele sin aviso")
            rescate.pon(t)
        } else if enTele, rescate.window != nil, teles.isEmpty {
            rescate.window = nil
            pide1080 = nil
            saleTele()
        }
    }

    /// Las ventanas que el iPad ha dado a la app
    private var ventanas: String {
        let r = UIApplication.shared.connectedScenes.map { $0.session.role == .windowApplication ? "iPad" : "tele" }
        return r.joined(separator: ", ")
    }

    /// Lo mismo que el botón principal del mando
    func pulsa() {
        web.evaluateJavaScript("window.__pulsa ? __pulsa() : 'el juego no ha cargado'") { [weak self] r, _ in
            let t: String = (r as? String) ?? "sin respuesta"
            self?.apunta("Empezar: \(t)")
        }
    }

    func pideHd() {
        if let f = pide1080 { f() }
    }

    private var cargado = false
    private var enlace: CADisplayLink?
    private var ultimo = ""
    private var vueltas = 0
    private var segundos = 0

    lazy var web: WKWebView = {
        let c = WKWebViewConfiguration()
        c.allowsInlineMediaPlayback = true
        c.mediaTypesRequiringUserActionForPlayback = []
        c.userContentController.addUserScript(WKUserScript(source: PUENTE, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        c.userContentController.add(self, name: "tele")
        let w = WKWebView(frame: CGRect(x: 0, y: 0, width: 1920, height: 1080), configuration: c)
        w.navigationDelegate = self
        w.isOpaque = true
        w.backgroundColor = MORADO
        w.scrollView.backgroundColor = MORADO
        w.scrollView.isScrollEnabled = false
        w.scrollView.contentInsetAdjustmentBehavior = .never
        w.isInspectable = true
        return w
    }()

    func empieza() {
        guard enlace == nil else { return }
        UIApplication.shared.isIdleTimerDisabled = true
        try? AVAudioSession.sharedInstance().setCategory(.playback)
        try? AVAudioSession.sharedInstance().setActive(true)
        let e = CADisplayLink(target: self, selector: #selector(fotograma))
        e.add(to: .main, forMode: .common)
        enlace = e
    }

    func entraTele(modos m: [String], pantalla: UIScreen) {
        modos = m
        let b = pantalla.bounds.size
        modoTele = "\(Int(b.width))×\(Int(b.height)) a \(pantalla.maximumFramesPerSecond) Hz"
        enTele = true
        aqui = false
        apunta("ventana puesta en la tele: \(modoTele)")
        carga()
        tele?.refresca()
    }

    func saleTele() { enTele = false; aqui = true; fps = 0; apunta("la tele se ha ido") }

    func recarga() { minFps = 0; segundos = 0; ultimo = ""; pintando = 0; conCartel = true; tele?.refresca(); web.load(URLRequest(url: JUEGO)) }

    func escribe(_ texto: String) {
        guard let d = try? JSONEncoder().encode(texto), let s = String(data: d, encoding: .utf8) else { return }
        web.evaluateJavaScript("window.__escribe ? __escribe(\(s)) : 'el juego no ha cargado'") { [weak self] r, _ in
            self?.aviso = (r as? String) ?? "no se ha podido escribir"
        }
    }

    // MARK: mandos

    @objc private func fotograma() {
        vueltas += 1
        let lista = Array(GCController.controllers().filter { $0.extendedGamepad != nil }.prefix(4))
        var datos: [[String: Any]] = []
        for c in lista {
            guard let g = c.extendedGamepad else { continue }
            datos.append(["id": nombre(c), "axes": ejes(g), "buttons": botones(g)])
        }
        guard let d = try? JSONSerialization.data(withJSONObject: datos, options: [.sortedKeys]),
              let s = String(data: d, encoding: .utf8) else { return }
        // Solo cuando algo cambia, y cada cuarto de segundo por si la página se ha recargado
        if enTele || aqui, s != ultimo || vueltas % 15 == 0 {
            web.evaluateJavaScript("window.__mandos && __mandos(\(s))", completionHandler: nil)
        }
        ultimo = s
        if vueltas % 6 == 0 {
            let n = lista.map { nombre($0) }
            if n != mandos { mandos = n }
            let p = datos.enumerated().compactMap { i, m -> String? in
                let b = (m["buttons"] as? [Double] ?? []).enumerated().filter { $0.element > 0.5 }.map { String($0.offset) }
                let t: String = b.joined(separator: " ")
                return b.isEmpty ? nil : "mando \(i): \(t)"
            }.joined(separator: " · ")
            let t = p.isEmpty ? "—" : p
            if t != pulsados { pulsados = t }
        }
        if vueltas % 60 == 0 {
            let n = UIScreen.screens.count
            if n != pantallas { pantallas = n; apunta("pantallas que ve la app: \(n)") }
            buscaTele()
            // Sin tele en dos segundos: que el juego se vea en el iPad
            if vueltas >= 120, !enTele, !cargado { cambiaSitio() }
        }
    }

    /// El juego mira el nombre para enseñar los dibujos de PlayStation o de Xbox
    private func nombre(_ c: GCController) -> String {
        let v = c.vendorName ?? "Mando"
        if c.extendedGamepad is GCDualSenseGamepad { return "DualSense Wireless Controller 054c" }
        if c.extendedGamepad is GCDualShockGamepad { return "DUALSHOCK 4 Wireless Controller 054c" }
        if c.extendedGamepad is GCXboxGamepad { return "Xbox Wireless Controller" }
        return v
    }

    private func redondea(_ v: Float) -> Double { (Double(v) * 100).rounded() / 100 }

    /// En la web, abajo es positivo; en Apple, al revés
    private func ejes(_ g: GCExtendedGamepad) -> [Double] {
        [redondea(g.leftThumbstick.xAxis.value), redondea(-g.leftThumbstick.yAxis.value),
         redondea(g.rightThumbstick.xAxis.value), redondea(-g.rightThumbstick.yAxis.value)]
    }

    private func botones(_ g: GCExtendedGamepad) -> [Double] {
        var pad: GCControllerButtonInput?
        if let q = g as? GCDualShockGamepad { pad = q.touchpadButton }
        if let q = g as? GCDualSenseGamepad { pad = q.touchpadButton }
        let b: [GCControllerButtonInput?] = [
            g.buttonA, g.buttonB, g.buttonX, g.buttonY,
            g.leftShoulder, g.rightShoulder, g.leftTrigger, g.rightTrigger,
            g.buttonOptions, g.buttonMenu, g.leftThumbstickButton, g.rightThumbstickButton,
            g.dpad.up, g.dpad.down, g.dpad.left, g.dpad.right, g.buttonHome, pad
        ]
        return b.map { redondea($0?.value ?? 0) }
    }

    // MARK: lo que cuenta la página

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let m = message.body as? [String: Any] else { return }
        fps = (m["fps"] as? NSNumber)?.intValue ?? 0
        let an = (m["ancho"] as? NSNumber)?.intValue ?? 0, al = (m["alto"] as? NSNumber)?.intValue ?? 0
        let pu = (m["puntos"] as? NSNumber)?.doubleValue ?? 1
        pagina = "\(an)×\(al), densidad \(pu)"
        segundos += 1
        let p = (m["punto"] as? String) ?? "—", f = (m["fallo"] as? String) ?? ""
        if p != punto { punto = p; apunta(p) }
        if f != fallo { fallo = f; if !f.isEmpty { apunta("fallo: \(f)") } }
        // Dos segundos seguidos pintando y sin la pantalla de carga: fuera el cartel
        let listo = (m["listo"] as? Bool) ?? false
        if listo && fps > 5 { pintando += 1 } else { pintando = 0 }
        if pintando == 2 { conCartel = false; apunta("el juego pinta: \(fps) por segundo") }
        tele?.refresca()
        if segundos > 20, fps > 0 { minFps = minFps == 0 ? fps : min(minFps, fps) } // los primeros segundos está cargando
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        caidas += 1
        apunta("el iPad ha cerrado la página")
        aviso = "El iPad ha cerrado la página (suele ser por memoria). Vuelve a cargar sola."
        recarga()
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        aviso = "No carga: \(error.localizedDescription)"
        apunta(aviso)
        tele?.refresca()
    }

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) { apunta("pide la página") }
    func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) { apunta("llega la página") }
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) { apunta("página cargada") }

    private func siNo(_ v: Bool) -> String { v ? "sí" : "no" }

    var informe: String {
        let duplica: Bool = UIScreen.screens.contains(where: { $0.mirrored != nil })
        let listaModos: String = modos.joined(separator: ", ")
        let listaMandos: String = mandos.joined(separator: ", ")
        var l: [String] = []
        l.append("DIAMONDS 3D en la tele, versión \(VERSION)")
        l.append("iPadOS \(UIDevice.current.systemVersion)")
        l.append("Ventana en la tele: \(siNo(enTele)), pantallas: \(UIScreen.screens.count)")
        l.append("Ventanas: \(ventanas), duplicando: \(siNo(duplica))")
        l.append("Modo: \(modoTele), disponibles: \(listaModos)")
        l.append("Vista previa de Playground: \(siNo(EN_PREVIA))")
        l.append("Página: \(pagina)")
        l.append("Imágenes por segundo: \(fps), la peor: \(minFps)")
        l.append("Mandos: \(listaMandos)")
        l.append("Cierres por memoria: \(caidas)")
        l.append("Punto: \(punto)")
        l.append("Fallo: \(fallo)")
        l.append("Aviso: \(aviso)")
        l.append("Cartel puesto: \(siNo(conCartel)), juego en el iPad: \(siNo(aqui))")
        l.append("Pasos:")
        l.append(contentsOf: pasos)
        return l.joined(separator: "\n")
    }
}
