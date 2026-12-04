import Testing
@testable import UmpireCore

let zone = StrikeZone(knee: 0.5, backShoulder: 1.5)
func judge(_ path: [Point3], error: Double = 0.005, coverage: Bool = true,
           arc: ArcAssessment = .legal, legality: Bool = true,
           ballSize: SoftballSize = .twelveInch) -> PitchCall {
    PitchJudge.evaluate(path: path, zone: zone, radius: ballSize.radiusMetres, positionError: error,
        coverageVerified: coverage, arc: arc, otherPitchRequirementsVerified: legality).call
}
func line(x: Double, z: Double) -> [Point3] { [.init(x, -0.2, z), .init(x, 0.7, z)] }

@Test func centralPitch() { #expect(judge(line(x: 0, z: 1)) == .strike) }
@Test func outsidePitch() { #expect(judge(line(x: 0.4, z: 1)) == .ball) }
@Test func ballEdgeCounts() { #expect(judge(line(x: 0.25, z: 1)) == .strike) }
@Test func borderlineAbstains() { #expect(judge(line(x: 0.26, z: 1), error: 0.02) == .uncertain) }
@Test func incompleteTrackAbstains() { #expect(judge([.init(0, 0.1, 1), .init(0, 0.3, 1)]) == .uncertain) }
@Test func occludedTrackAbstains() { #expect(judge(line(x: 0, z: 1), coverage: false) == .uncertain) }
@Test func illegalArcOnTakenPitch() { #expect(judge(line(x: 0, z: 1), arc: .illegal) == .ball) }
@Test func unknownLegalityAbstains() { #expect(judge(line(x: 0, z: 1), legality: false) == .uncertain) }
@Test func entersAfterFrontEdge() {
    #expect(judge([.init(0, -0.2, 2), .init(0, 0.7, 0.7)]) == .strike)
}
@Test func taperedRearPlateIsNotRectangle() {
    // Only descends to zone height after passing the wide section of the plate.
    #expect(judge([.init(0.21, -0.2, 2.4), .init(0.21, 0.7, 0.9)]) == .ball)
}
@Test func nanDataAbstains() { #expect(judge(line(x: .nan, z: 1)) == .uncertain) }
@Test func invalidZoneAbstains() {
    #expect(PitchJudge.evaluate(path: line(x: 0, z: 1), zone: .init(knee: 1.6, backShoulder: 1),
        radius: SoftballSize.twelveInch.radiusMetres,
        positionError: 0, coverageVerified: true, arc: .legal,
        otherPitchRequirementsVerified: true).call == .uncertain)
}

@Test func ballSizeChangesGrazingCall() {
    // Centre is 46 mm outside the plate edge: the 12-inch ball reaches the
    // zone, whereas the 11-inch ball misses it, with a 1 mm error bound.
    let path = line(x: PitchJudge.plateWidth / 2 + 0.046, z: 1)
    #expect(judge(path, error: 0.001, ballSize: .twelveInch) == .strike)
    #expect(judge(path, error: 0.001, ballSize: .elevenInch) == .ball)
}

@Test func inchesRepresentCircumference() {
    #expect(abs(SoftballSize.twelveInch.radiusMetres - 0.04851042665) < 1e-9)
    #expect(abs(SoftballSize.elevenInch.radiusMetres - 0.04446789110) < 1e-9)
}
@Test func wbscArcBounds() {
    #expect(ArcAssessment.wbsc(apex: 3.3, error: 0.05) == .legal)
    #expect(ArcAssessment.wbsc(apex: 3.7, error: 0.01) == .illegal)
    #expect(ArcAssessment.wbsc(apex: 1.83, error: 0.02) == .unknown)
}
