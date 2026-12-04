import SwiftUI

struct PitchLabView: View {
    let glasses: GlassesController
    @AppStorage("zone.knee") private var knee = 0.50
    @AppStorage("zone.shoulder") private var shoulder = 1.45
    @AppStorage("pitch.ballSize") private var ballSize: SoftballSize = .twelveInch
    @State private var lateral = 0.0
    @State private var height = 1.0
    @State private var apex = 2.5
    @State private var uncertainty = 0.01
    @State private var interrupted = false
    private var zone: StrikeZone { .init(knee: knee, backShoulder: shoulder) }
    private var decision: PitchDecision {
        PitchJudge.evaluate(
            path: [.init(lateral, -0.2, height), .init(lateral, 0.7, height)],
            zone: zone, radius: ballSize.radiusMetres,
            positionError: uncertainty, coverageVerified: !interrupted,
            arc: .wbsc(apex: apex, error: 0.02), otherPitchRequirementsVerified: true)
    }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                VStack(alignment: .leading, spacing: 8) {
                    Label("SIMULATION", systemImage: "testtube.2")
                        .font(.caption.bold()).foregroundStyle(.orange)
                    Text("See the zone.").font(.largeTitle.bold())
                    Text("WBSC slow pitch · iOS prototype").foregroundStyle(.secondary)
                }
                ZoneDiagram(zone: zone, ballSize: ballSize, lateral: lateral, height: height, call: decision.call)
                    .frame(height: 280)
                    .padding().background(.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 24))
                VStack(alignment: .leading, spacing: 8) {
                    Text(decision.call.rawValue).font(.system(.largeTitle, design: .rounded).bold())
                        .foregroundStyle(decision.call.color)
                    Text(decision.reason).foregroundStyle(.secondary)
                    Text("Synthetic taken pitch. All other delivery requirements are assumed legal.")
                        .font(.caption).foregroundStyle(.orange)
                }
                GroupBox("Simulated pitch") {
                    VStack(spacing: 16) {
                        Picker("Ball circumference", selection: $ballSize) {
                            ForEach(SoftballSize.allCases) { size in
                                Text(size.label).tag(size)
                            }
                        }
                        .pickerStyle(.segmented)
                        .accessibilityLabel("Ball circumference")
                        Text("BBH: big ball hitter · SBH: small ball hitter")
                            .font(.caption).foregroundStyle(.secondary)
                        metreSlider("Left / right of plate centre", value: $lateral, range: -0.5...0.5)
                        metreSlider("Ball centre above ground", value: $height, range: 0.2...2)
                        metreSlider("Pitch apex above ground", value: $apex, range: 1.3...4.2)
                        metreSlider("Position error bound", value: $uncertainty, range: 0...0.08)
                        Toggle("Track interrupted / ball obscured", isOn: $interrupted)
                    }.padding(.top, 10)
                }
                GroupBox("Batter’s natural stance") {
                    VStack(spacing: 16) {
                        metreSlider("Knee height", value: $knee, range: 0.3...0.8)
                        metreSlider("Back shoulder height", value: $shoulder, range: 0.9...1.9)
                        Text("Manual demo dimensions. The zone remains over home plate regardless of where the batter stands.")
                            .font(.caption).foregroundStyle(.secondary)
                    }.padding(.top, 10)
                }
                Button {
                    let image = HUDRenderer.render(zone: zone, ballSize: ballSize, lateral: lateral, height: height, decision: decision)
                    Task { await glasses.sendDemo(image) }
                } label: {
                    Label("Send simulation to glasses", systemImage: "eyeglasses")
                        .frame(maxWidth: .infinity).padding(.vertical, 8)
                }
                .buttonStyle(.borderedProminent)
                .disabled(!glasses.displayReady || glasses.sending)
                Text(glasses.displayReady ? "Sends a labelled test diagram, without alignment to the field." : "Connect the glasses display in the Glasses tab to send a test.")
                    .font(.caption).foregroundStyle(.secondary)
                Text("Live pitch calls are unavailable. Plate calibration, ball detection, 3D reconstruction and eye-to-display alignment still require implementation and hardware validation.")
                    .font(.footnote).foregroundStyle(.secondary)
            }.padding(22)
        }
        .navigationTitle("SoftballMetaUmpire")
        .navigationBarTitleDisplayMode(.inline)
    }
    private func metreSlider(_ title: String, value: Binding<Double>, range: ClosedRange<Double>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title).font(.subheadline)
                Spacer()
                Text(value.wrappedValue, format: .number.precision(.fractionLength(2))).monospacedDigit()
                Text("m").foregroundStyle(.secondary)
            }
            Slider(value: value, in: range, step: 0.005).accessibilityLabel(title)
        }
    }
}

extension PitchCall {
    var color: Color {
        switch self { case .strike: .mint; case .ball: .cyan; case .uncertain: .orange }
    }
}

struct ZoneDiagram: View {
    let zone: StrikeZone
    let ballSize: SoftballSize
    let lateral: Double
    let height: Double
    let call: PitchCall
    var body: some View {
        Canvas { context, size in
            let scale = min(size.width / 1.2, size.height / 2.2)
            func point(_ x: Double, _ z: Double) -> CGPoint {
                .init(x: size.width/2 + x*scale, y: size.height - 24 - z*scale)
            }
            let rect = CGRect(x: point(-0.2159, zone.backShoulder).x,
                              y: point(0, zone.backShoulder).y,
                              width: 0.4318*scale, height: (zone.backShoulder-zone.knee)*scale)
            context.fill(Path(rect), with: .color(.mint.opacity(0.08)))
            context.stroke(Path(rect), with: .color(.mint), lineWidth: 2)
            for fraction in [1.0/3, 2.0/3] {
                var grid = Path()
                grid.move(to: .init(x: rect.minX + rect.width*fraction, y: rect.minY))
                grid.addLine(to: .init(x: rect.minX + rect.width*fraction, y: rect.maxY))
                grid.move(to: .init(x: rect.minX, y: rect.minY + rect.height*fraction))
                grid.addLine(to: .init(x: rect.maxX, y: rect.minY + rect.height*fraction))
                context.stroke(grid, with: .color(.mint.opacity(0.25)), lineWidth: 1)
            }
            let ball = point(lateral, height), radius = ballSize.radiusMetres*scale
            context.fill(Path(ellipseIn: CGRect(x: ball.x-radius, y: ball.y-radius, width: radius*2, height: radius*2)), with: .color(call.color))
            context.draw(Text("BACK SHOULDER").font(.system(size: 10)).foregroundStyle(.secondary), at: .init(x: rect.midX, y: rect.minY-14))
            context.draw(Text("KNEES").font(.system(size: 10)).foregroundStyle(.secondary), at: .init(x: rect.midX, y: rect.maxY+14))
            context.draw(Text("FRONT VIEW · SCHEMATIC").font(.system(size: 9)).foregroundStyle(.secondary), at: .init(x: size.width/2, y: size.height-4))
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Simulated strike zone. \(ballSize.rawValue)-inch circumference ball. Ball centre \(height.formatted()) metres high, \(lateral.formatted()) metres from centre. \(call.rawValue).")
    }
}
