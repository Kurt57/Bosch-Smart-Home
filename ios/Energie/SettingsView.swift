import SwiftUI
import UIKit

/// The address of the bridge, and how the connection is doing.
struct SettingsView: View {
    @EnvironmentObject private var store: EnergyStore
    @AppStorage(Bridge.addressKey) private var address = ""
    @AppStorage("keepAwake") private var keepAwake = false
    @State private var draft = ""
    @State private var result: (ok: Bool, text: String)?
    @State private var busy = false
    /// the very first start: explain what this is about
    var first = false

    private var health: J { store("health") }

    var body: some View {
        Page(first ? "Willkommen" : "Setup", sub: first ? "Sonne, Wärme und Auto auf einen Blick" : nil, tint: Ink.grid, second: Ink.sun, paths: ["health"]) {
            Card("Deine Bridge", icon: "network", tint: Ink.grid) {
                Text("Die Adresse steht auch oben im Browser, wenn du die Web-App öffnest.").font(.subheadline).foregroundStyle(Ink.text2)
                TextField("z. B. mein-mac.local:8090", text: $draft)
                    .textInputAutocapitalization(.never).autocorrectionDisabled().keyboardType(.URL).submitLabel(.go)
                    .onSubmit { connect() }
                    .padding(.horizontal, 14).frame(minHeight: 50)
                    .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .accessibilityIdentifier("address")
                Button(action: connect) {
                    HStack {
                        if busy { ProgressView().tint(Ink.night) }
                        Text(busy ? "Suche die Bridge …" : "Verbinden").font(.system(size: 17, weight: .semibold, design: .rounded))
                    }
                    .foregroundStyle(Ink.night).frame(maxWidth: .infinity, minHeight: 50)
                    .background(LinearGradient(colors: [Ink.battery, Ink.car], startPoint: .leading, endPoint: .trailing), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(.plain)
                .disabled(busy || draft.trimmingCharacters(in: .whitespaces).isEmpty)
                if let result {
                    Label(result.text, systemImage: result.ok ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                        .font(.subheadline).foregroundStyle(result.ok ? Ink.battery : Ink.sun)
                }
            }
            Card("Unterwegs", icon: "globe.europe.africa.fill", tint: Ink.car) {
                Text("Außerhalb deines WLANs erreicht die App die Bridge über Tailscale. Trag dann hier die Tailscale-Adresse des Computers ein – sie funktioniert auch zu Hause.")
                    .font(.subheadline).foregroundStyle(Ink.text2)
            }
            if !first {
                if health.exists {
                    Card("Verbunden ist", icon: "checkmark.seal.fill", tint: Ink.battery) {
                        FactRows(facts: [
                            device("PV-Anlage", health.fronius_connected.flag),
                            device("Wärmepumpe", health.homecom_connected.flag),
                            device("E-Auto", health.bmw_connected.flag || health.ha_connected.flag),
                            Fact("Strompreis", Fmt.num(store.price * 100, 1) + " ct/kWh")
                        ])
                        if health.mode.string == "demo" { Text("Die Bridge zeigt gerade Demo-Daten.").font(.caption).foregroundStyle(Ink.sun) }
                    }
                }
                Card("Anzeige", icon: "iphone", tint: Ink.sun) {
                    Toggle("Bildschirm anlassen", isOn: $keepAwake).tint(Ink.battery)
                }
                Text("Energie \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "") · Die Werte kommen direkt von deiner Bridge, nichts geht an einen fremden Dienst.")
                    .font(.caption).foregroundStyle(Ink.text2).multilineTextAlignment(.center).padding(.top, 4)
            }
        }
        .onAppear { if draft.isEmpty { draft = address } }
        .onChange(of: keepAwake) { _, on in UIApplication.shared.isIdleTimerDisabled = on }
        .polling(["health", "pv?days=1"], every: 60)
    }

    private func device(_ name: String, _ on: Bool) -> Fact { Fact(name, on ? "verbunden" : "nicht verbunden", tone: on ? Ink.battery : Ink.text2) }

    private func connect() {
        let wanted = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !wanted.isEmpty, !busy else { return }
        busy = true
        result = nil
        Task {
            let answer = await Bridge.check(wanted)
            busy = false
            withAnimation { result = answer }
            guard answer.ok else { return }
            if wanted != address { store.reset() }
            BridgeLogin.shared.needed = false       // maybe another bridge now: ask it afresh
            address = wanted
            BridgeLogin.shared.restore()
        }
    }
}

/// The code to confirm on a device that is already signed in.
struct LoginView: View {
    @ObservedObject var login: BridgeLogin
    @AppStorage(Bridge.addressKey) private var address = ""

    var body: some View {
        VStack(spacing: 22) {
            Spacer()
            Image(systemName: "lock.iphone").font(.system(size: 54, weight: .semibold)).foregroundStyle(Ink.battery)
            Text("Dieses iPhone freigeben").font(.system(size: 28, weight: .bold, design: .rounded))
            Text("Deine Bridge ist mit einem Passwort geschützt. Öffne die Web-App: Setup → System → Passwort & Geräte. Gib dort diesen Code ein.")
                .font(.body).foregroundStyle(Ink.text2).multilineTextAlignment(.center)
            Text(login.code.map { "\($0.prefix(3)) \($0.dropFirst(3))" } ?? "··· ···").number(58, .bold).textSelection(.enabled)
            Text(login.problem ?? "Danach geht es hier von selbst weiter.").font(.footnote).foregroundStyle(Ink.text2)
            Spacer()
            Button("Andere Bridge eintragen") {
                login.needed = false
                address = ""
            }
            .font(.subheadline.weight(.semibold)).foregroundStyle(Ink.text2).padding(.bottom, 20)
        }
        .padding(.horizontal, 28)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { Aurora(tint: Ink.battery) }
        .task { await login.run() }
    }
}
