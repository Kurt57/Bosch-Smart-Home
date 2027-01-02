// Energie – die iPhone-App zur Energie-Bridge: Sonne, Wärmepumpe und E-Auto.
//
// Die App rechnet fast nichts selbst: Sie holt fertige Werte von der Bridge im
// Heimnetz und zeigt sie. Nur Standard-Schnittstellen von iOS; die eine Ausnahme
// ist Tailscales eigene Bibliothek für unterwegs (Remote.swift, ios/Tailnet).

import SwiftUI
import UIKit

@main
struct EnergieApp: App {
    var body: some Scene {
        WindowGroup { RootView() }
    }
}

struct RootView: View {
    @StateObject private var store = EnergyStore()
    @ObservedObject private var login = BridgeLogin.shared
    @AppStorage(Bridge.addressKey) private var address = ""
    @AppStorage("keepAwake") private var keepAwake = false
    @State private var page = Launch.text("page") ?? "now"
    @Environment(\.scenePhase) private var phase

    var body: some View {
        Group {
            if address.isEmpty {
                SettingsView(first: true)
            } else if login.needed {
                LoginView(login: login)
            } else if page == "data" {
                NavigationStack { HeatDataView() }
            } else if page == "house" {
                HouseScreen()
            } else {
                pages
            }
        }
        .environmentObject(store)
        .preferredColorScheme(.dark)
        .environment(\.locale, Fmt.locale)
        .onChange(of: phase) { _, now in if now == .background { Way.shared.forget() } }
        .onAppear {
            login.restore()
            UIApplication.shared.isIdleTimerDisabled = keepAwake
        }
    }

    private var pages: some View {
        TabView(selection: $page) {
            NowView(open: { place in page = ["heat": "heat", "car": "car"][place] ?? "solar" })
                .tabItem { Label("Jetzt", systemImage: "bolt.house.fill") }.tag("now")
            SolarView().tabItem { Label("Solar", systemImage: "sun.max.fill") }.tag("solar")
            HeatView().tabItem { Label("Wärme", systemImage: "flame.fill") }.tag("heat")
            CarView().tabItem { Label("Auto", systemImage: "car.fill") }.tag("car")
            SettingsView().tabItem { Label("Setup", systemImage: "gearshape.fill") }.tag("setup")
        }
        .tint(Ink.sun)
        .sensoryFeedback(.selection, trigger: page)
        .polling(["health", "pv?days=1"], every: 300)
    }
}
