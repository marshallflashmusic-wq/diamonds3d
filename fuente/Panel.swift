import SwiftUI
import UIKit

/// El panel del iPad
struct Panel: View {
    @EnvironmentObject var m: Modelo
    @State private var texto = ""
    @State private var copiado = false
    @State private var abierto = false
    private let morado = Color(red: 0.596, green: 0.314, blue: 0.675)

    /// El juego llena la pantalla; el panel solo sale al pedirlo o si el juego está en la tele
    var body: some View {
        ZStack {
            Color(uiColor: MORADO).ignoresSafeArea()
            if m.aqui { JuegoAqui().ignoresSafeArea() }
            if hayPanel { panel } else { abridor }
        }
        .foregroundStyle(Color.white)
        .tint(morado)
        .preferredColorScheme(.dark)
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
        .onAppear { m.empieza() }
    }

    private var hayPanel: Bool { abierto || !m.aqui }

    private var abridor: some View {
        HStack {
            Spacer()
            Button(action: { abierto = true }) {
                Image(systemName: "gearshape.fill")
                    .font(.title3)
                    .foregroundStyle(Color.white)
                    .frame(width: 44, height: 44)
                    .background(Color.black.opacity(0.35))
                    .clipShape(Circle())
            }
            .opacity(0.45)
            .padding(.trailing, 10)
        }
    }

    private var panel: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                cabecera
                datos
                escribir
                botones
                pasos
            }
            .padding(32)
            .frame(maxWidth: 820, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(Color(uiColor: MORADO).ignoresSafeArea())
    }

    private var cabecera: some View {
        VStack(alignment: .leading, spacing: 22) {
            Text("DIAMONDS 3D · versión \(VERSION)").font(.largeTitle.weight(.heavy))
            Text(estado).font(.title3)
            HStack(spacing: 14) {
                if m.aqui { Button("Volver al juego") { abierto = false } }
                Button("Empezar") { empieza() }.disabled(parado)
            }
            .font(.title2.weight(.bold))
            .buttonStyle(.borderedProminent)
        }
    }

    private var datos: some View {
        VStack(alignment: .leading, spacing: 8) {
            dato("Tele", m.modoTele)
            dato("Página", m.pagina)
            dato("Imágenes por segundo", "\(m.fps) (la peor, \(m.minFps))")
            dato("Mandos", m.mandos.joined(separator: ", "))
            dato("Botones pulsados", m.pulsados)
            dato("Cierres por memoria", "\(m.caidas)")
        }
    }

    private var escribir: some View {
        HStack {
            TextField("Nombre, PIN o código de sala", text: $texto)
                .textFieldStyle(.roundedBorder)
                .foregroundStyle(Color.primary)
                .autocorrectionDisabled()
            Button("Escribir en el juego") { m.escribe(texto) }
                .buttonStyle(.borderedProminent)
                .disabled(parado)
        }
    }

    private var botones: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 14) {
                Button("Cambiar entre iPad y tele") { m.cambiaSitio() }
                Button("Otra manera") { m.aLaAntigua() }.disabled(m.enTele)
                Button("Pedir 1080p") { m.pideHd() }.disabled(!m.enTele)
            }
            HStack(spacing: 14) {
                Button("Volver a cargar el juego") { m.recarga() }.disabled(parado)
                Button("Copiar informe") { copia() }
                if copiado { Text("Copiado") }
            }
        }
        .buttonStyle(.bordered)
    }

    private var pasos: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(m.aviso).foregroundStyle(Color.yellow)
            Text(m.pasos.joined(separator: "\n")).font(.footnote.monospaced())
        }
    }

    /// El juego no está en ningún sitio
    private var parado: Bool { !m.enTele && !m.aqui }

    private func empieza() {
        m.pulsa()
        abierto = false
    }

    private func copia() {
        UIPasteboard.general.string = m.informe
        copiado = true
    }

    private var estado: String {
        if m.enTele { return "El juego está en la tele. Pulsa «Empezar» o un botón del mando." }
        if m.pantallas > 1 { return "Veo la tele, pero el iPad no me da su ventana. Toca «Otra manera»; si sigue igual, copia el informe." }
        return "No veo ninguna tele. Mientras, el juego se ve en el iPad, a pantalla completa."
    }

    private func dato(_ t: String, _ v: String) -> some View {
        HStack(alignment: .top) {
            Text(t).foregroundStyle(Color.white.opacity(0.6)).frame(width: 210, alignment: .leading)
            Text(v).monospacedDigit()
        }
    }
}
