import SwiftUI
import UIKit
import WebKit
import GameController

/// La ventana de la tele
@objc(TeleEscena)
final class TeleEscena: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        guard let escena = scene as? UIWindowScene, session.role != .windowApplication else { return }
        Modelo.uno.apunta("llega la ventana de la tele")
        pon(escena)
    }

    func pon(_ escena: UIWindowScene) {
        monta(escena, hd: false)
        Modelo.uno.pide1080 = { [weak self, weak escena] in
            guard let self, let escena else { return }
            self.monta(escena, hd: true)
        }
    }

    /// Sin tocar el modo de la tele, salvo que se pida: cambiarlo puede dejarla en negro
    private func monta(_ escena: UIWindowScene, hd: Bool) {
        let tele = escena.screen
        let modos = tele.availableModes
        window?.isHidden = true
        window = nil
        // El modo se cambia sin ventana puesta
        if hd, let m = modos.last(where: { $0.size == CGSize(width: 1920, height: 1080) }) { tele.currentMode = m }
        let v = UIWindow(windowScene: escena)
        v.backgroundColor = MORADO
        v.rootViewController = PantallaJuego()
        v.makeKeyAndVisible()
        window = v
        Modelo.uno.entraTele(modos: modos.map { "\(Int($0.size.width))×\(Int($0.size.height))" }, pantalla: tele)
    }

    func sceneDidDisconnect(_ scene: UIScene) {
        window = nil
        Modelo.uno.pide1080 = nil
        Modelo.uno.saleTele()
    }
}

/// El juego y, encima, un cartel que no se quita hasta que la página pinta
final class PantallaJuego: UIViewController {
    private let cartel = UILabel()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = MORADO
        cartel.backgroundColor = MORADO
        cartel.textColor = .white
        cartel.textAlignment = .center
        cartel.numberOfLines = 0
        cartel.font = .systemFont(ofSize: 44, weight: .bold)
        view.addSubview(cartel)
        Modelo.uno.tele = self
        coge()
        refresca()
    }

    func coge() {
        let w = Modelo.uno.web
        w.removeFromSuperview()
        view.insertSubview(w, belowSubview: cartel)
        view.setNeedsLayout()
    }

    func refresca() {
        cartel.text = Modelo.uno.textoCartel
        cartel.isHidden = !Modelo.uno.conCartel
    }

    /// La página mide siempre 1920 de ancho y se estira hasta llenar: en una tele 4K no dibuja de más
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        cartel.frame = view.bounds
        let w = Modelo.uno.web
        guard w.superview === view, view.bounds.width > 0 else { return }
        let k = view.bounds.width / 1920
        w.transform = .identity
        w.bounds = CGRect(x: 0, y: 0, width: 1920, height: (view.bounds.height / k).rounded())
        w.center = CGPoint(x: view.bounds.midX, y: view.bounds.midY)
        w.transform = CGAffineTransform(scaleX: k, y: k)
    }
}

/// El juego dentro del iPad, para saber si lo que falla es la tele o la página
struct JuegoAqui: UIViewRepresentable {
    func makeUIView(context: Context) -> Marco { Marco(frame: .zero) }
    func updateUIView(_ v: Marco, context: Context) {}
}

final class Marco: UIView {
    override init(frame: CGRect) {
        super.init(frame: frame)
        let w = Modelo.uno.web
        w.removeFromSuperview()
        w.transform = .identity
        addSubview(w)
        // Los botones del mando, al juego y no a los menús del iPad
        let botones = GCEventInteraction()
        botones.handledEventTypes = .gamepad
        addInteraction(botones)
    }
    override func didMoveToWindow() {
        super.didMoveToWindow()
        let w = Modelo.uno.web
        if window != nil, w.superview === self { w.becomeFirstResponder() }
    }
    required init?(coder: NSCoder) { fatalError() }
    override func layoutSubviews() {
        super.layoutSubviews()
        let w = Modelo.uno.web
        if w.superview === self { w.frame = bounds }
    }
}
