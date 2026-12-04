import Foundation
import Observation
import UIKit
import MWDATCore
import MWDATCamera
import MWDATDisplay

@MainActor @Observable
final class GlassesController {
    private(set) var registration = "Not registered"
    private(set) var status = "Disconnected"
    private(set) var cameraStatus = "Stopped"
    private(set) var displayReady = false
    private(set) var cameraActive = false
    private(set) var sending = false
    private(set) var busy = false
    private(set) var error: String?
    private(set) var frame: UIImage?
    var hasSession: Bool { session != nil }

    @ObservationIgnored private var configured = false
    @ObservationIgnored private var deviceSelector: AutoDeviceSelector?
    @ObservationIgnored private var session: DeviceSession?
    @ObservationIgnored private var display: Display?
    @ObservationIgnored private var camera: Camera?
    @ObservationIgnored private var displayToken: AnyListenerToken?
    @ObservationIgnored private var frameToken: AnyListenerToken?
    @ObservationIgnored private var cameraStateToken: AnyListenerToken?
    @ObservationIgnored private var cameraErrorToken: AnyListenerToken?
    @ObservationIgnored private var registrationTask: Task<Void, Never>?
    @ObservationIgnored private var sessionTask: Task<Void, Never>?
    @ObservationIgnored private var errorTask: Task<Void, Never>?
    @ObservationIgnored private var timeoutTask: Task<Void, Never>?
    @ObservationIgnored private var generation = UUID()
    @ObservationIgnored private var cameraGeneration = UUID()

    init() {
        do {
            try Wearables.configure()
            configured = true
            // Keep discovery alive before Connect is tapped; an on-demand selector
            // can otherwise race its first device update.
            deviceSelector = AutoDeviceSelector(wearables: Wearables.shared, filter: {
                $0.supportsDisplay() && $0.linkState == .connected && $0.compatibility() == .compatible
            })
            let states = Wearables.shared.registrationStateStream()
            registrationTask = Task { [weak self] in
                for await state in states {
                    guard let self, !Task.isCancelled else { return }
                    self.registration = String(describing: state)
                    if state == .available || state == .unavailable { self.disconnect() }
                }
            }
        } catch { self.error = "Meta SDK setup failed: \(error.localizedDescription)" }
    }

    func register() async {
        guard configured, !busy else { return }
        busy = true; error = nil
        defer { busy = false }
        do { try await Wearables.shared.startRegistration() }
        catch { self.error = error.localizedDescription }
    }

    func handleCallback(_ url: URL) async {
        guard configured, url.scheme == "softballmetaumpire",
              URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?
                .contains(where: { $0.name == "metaWearablesAction" }) == true else { return }
        do { _ = try await Wearables.shared.handleUrl(url) }
        catch { self.error = error.localizedDescription }
    }

    func connect() {
        guard configured, session == nil, let deviceSelector else { return }
        error = nil
        do {
            let wearables = Wearables.shared
            let connection = try wearables.createSession(deviceSelector: deviceSelector)
            session = connection
            let id = UUID(); generation = id
            status = "Connecting"; busy = true
            let states = connection.stateStream()
            let errors = connection.errorStream()
            sessionTask = Task { [weak self] in
                for await state in states {
                    guard let self, self.generation == id, !Task.isCancelled else { return }
                    switch state {
                    case .started:
                        self.attachDisplay()
                    case .paused:
                        self.disconnect(); self.status = "Paused · reconnect"
                    case .stopping, .stopped:
                        self.disconnect()
                    default: break
                    }
                }
            }
            errorTask = Task { [weak self] in
                for await error in errors {
                    guard let self, self.generation == id, !Task.isCancelled else { return }
                    self.disconnect(); self.error = error.localizedDescription
                }
            }
            timeoutTask = Task { [weak self] in
                do { try await Task.sleep(for: .seconds(15)) } catch { return }
                guard let self, self.generation == id, !self.displayReady else { return }
                self.disconnect(); self.error = "Display connection timed out. Check glasses, firmware and Developer Mode."
            }
            try connection.start()
        } catch {
            disconnect(); self.error = error.localizedDescription
        }
    }

    private func attachDisplay() {
        guard let session, display == nil else { return }
        do {
            let capability = try session.addDisplay()
            display = capability
            let id = generation
            displayToken = capability.statePublisher.listen { [weak self] state in
                Task { @MainActor in
                    guard let self, self.generation == id else { return }
                    switch state {
                    case .started:
                        self.displayReady = true; self.busy = false; self.status = "Display ready"
                        self.timeoutTask?.cancel(); self.timeoutTask = nil
                    case .stopping, .stopped:
                        self.disconnect()
                    default: break
                    }
                }
            }
            capability.start()
        } catch { disconnect(); self.error = error.localizedDescription }
    }

    func startCamera() async {
        guard let session, displayReady, camera == nil, !busy else { return }
        let id = generation
        busy = true; error = nil
        defer { if generation == id { busy = false } }
        do {
            let wearables = Wearables.shared
            if try await wearables.checkPermissionStatus(.camera) != .granted {
                guard try await wearables.requestPermission(.camera) == .granted else {
                    error = "Camera permission was not granted."; return
                }
            }
            guard generation == id, displayReady else { return }
            guard let capability = try session.addCamera(config: StreamConfiguration(
                videoCodec: .raw, resolution: .high, frameRate: 30)) else {
                error = "Camera could not attach to the session."; return
            }
            camera = capability
            let cameraID = UUID(); cameraGeneration = cameraID
            cameraActive = true; cameraStatus = "Starting"
            frameToken = capability.stream.videoFramePublisher.listen { [weak self] videoFrame in
                // Decoding is performed on the SDK callback queue, before entering the main actor.
                guard let image = videoFrame.makeUIImage() else { return }
                Task { @MainActor in
                    guard let self, self.generation == id, self.cameraGeneration == cameraID else { return }
                    self.frame = image
                }
            }
            cameraStateToken = capability.stream.statePublisher.listen { [weak self] state in
                Task { @MainActor in
                    guard let self, self.generation == id, self.cameraGeneration == cameraID else { return }
                    self.cameraStatus = String(describing: state)
                    if state == .paused || state == .stopped { self.stopCamera() }
                }
            }
            cameraErrorToken = capability.stream.errorPublisher.listen { [weak self] error in
                Task { @MainActor in
                    guard let self, self.generation == id, self.cameraGeneration == cameraID else { return }
                    self.stopCamera(); self.error = error.localizedDescription
                }
            }
            capability.stream.start()
        } catch { self.error = error.localizedDescription }
    }

    func sendDemo(_ image: UIImage) async {
        guard let display, displayReady, !sending else { return }
        sending = true; error = nil
        let id = generation
        defer { if generation == id { sending = false } }
        do {
            try await display.send(FlexBox(direction: .column) {
                MWDATDisplay.Image(image: image, sizePreset: .fill)
            })
        } catch { if generation == id { self.error = error.localizedDescription } }
    }

    func stopCamera() {
        cameraGeneration = UUID()
        frameToken = nil; cameraStateToken = nil; cameraErrorToken = nil
        camera?.stop(); camera = nil; frame = nil
        cameraActive = false; cameraStatus = "Stopped"
    }

    func disconnect() {
        generation = UUID()
        timeoutTask?.cancel(); timeoutTask = nil
        sessionTask?.cancel(); sessionTask = nil
        errorTask?.cancel(); errorTask = nil
        stopCamera()
        displayToken = nil
        session?.stop(); display = nil; session = nil
        displayReady = false; busy = false; sending = false; status = "Disconnected"
    }
}
