import SwiftUI

struct GlassesView: View {
    let glasses: GlassesController
    var body: some View {
        List {
            Section("Connection") {
                Label("Meta Ray-Ban Display", systemImage: "eyeglasses")
                LabeledContent("Registration", value: glasses.registration)
                LabeledContent("Session", value: glasses.status)
                LabeledContent("Camera", value: glasses.cameraStatus)
                if let error = glasses.error {
                    Text(error).foregroundStyle(.orange).textSelection(.enabled)
                }
            }
            Section {
                Button("Register with Meta AI") { Task { await glasses.register() } }
                    .disabled(glasses.busy)
                Button("Connect display") { glasses.connect() }
                    .disabled(glasses.busy || glasses.hasSession)
                Button("Start glasses camera preview") { Task { await glasses.startCamera() } }
                    .disabled(!glasses.displayReady || glasses.cameraActive || glasses.busy)
                Button("Stop camera preview") { glasses.stopCamera() }.disabled(!glasses.cameraActive)
                Button("Disconnect", role: .destructive) { glasses.disconnect() }.disabled(!glasses.hasSession)
            }
            if let image = glasses.frame {
                Section("Glasses camera · no pitch tracking") {
                    Image(uiImage: image).resizable().scaledToFit()
                    Text("Camera frames are previewed only. No automated call is derived from this video.")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            Section("Before connecting") {
                Text("Install Meta AI on the iPhone, pair these glasses, and enable Developer Mode. Sign this app with your Apple development team before installing it on the phone.")
                Text("Phone-in-pocket operation, including screen lock, continuous processing, battery and thermal behaviour, still needs physical-device testing.")
                Text("If the session pauses or disconnects, reconnect before continuing.")
            }.font(.footnote)
        }
        .navigationTitle("Glasses")
    }
}
