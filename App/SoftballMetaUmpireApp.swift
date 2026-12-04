import SwiftUI

@main
struct SoftballMetaUmpireApp: App {
    @State private var glasses = GlassesController()
    var body: some Scene {
        WindowGroup {
            TabView {
                NavigationStack { PitchLabView(glasses: glasses) }
                    .tabItem { Label("Pitch lab", systemImage: "sportscourt") }
                NavigationStack { GlassesView(glasses: glasses) }
                    .tabItem { Label("Glasses", systemImage: "eyeglasses") }
            }
            .tint(.mint)
            .preferredColorScheme(.dark)
            .onOpenURL { url in Task { await glasses.handleCallback(url) } }
        }
    }
}
