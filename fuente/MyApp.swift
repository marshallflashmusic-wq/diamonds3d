// DIAMONDS 3D en la tele: el juego a pantalla completa por HDMI y este panel en el iPad
import SwiftUI
import UIKit

@main
struct DiamondsTeleApp: App {
    @UIApplicationDelegateAdaptor(Arranque.self) var arranque
    var body: some Scene {
        WindowGroup { Panel().environmentObject(Modelo.uno) }
    }
}

final class Arranque: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication, configurationForConnecting sesion: UISceneSession,
                     options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        let esTele = sesion.role != .windowApplication
        Modelo.uno.apunta(esTele ? "el iPad ofrece la ventana de la tele" : "ventana del iPad")
        if esTele {
            let c = UISceneConfiguration(name: "Tele", sessionRole: sesion.role)
            c.delegateClass = TeleEscena.self
            return c
        }
        return UISceneConfiguration(name: nil, sessionRole: sesion.role)
    }
}
