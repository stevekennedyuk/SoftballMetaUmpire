import Foundation

/// Nominal circumference in inches; selected explicitly for each batter/pitch.
public enum SoftballSize: Int, CaseIterable, Sendable, Identifiable {
    case twelveInch = 12
    case elevenInch = 11
    public var id: Int { rawValue }
    public var label: String {
        switch self {
        case .twelveInch: "BBH · 12-inch"
        case .elevenInch: "SBH · 11-inch"
        }
    }
    public var radiusMetres: Double { Double(rawValue) * 0.0254 / (2 * Double.pi) }
}

/// Metres in a plate-fixed frame: x = lateral, y = pitcher to catcher,
/// z = height above ground. Front edge is y=0; rear point is y=0.4318.
public struct Point3: Sendable {
    public var x: Double
    public var y: Double
    public var z: Double
    public init(_ x: Double, _ y: Double, _ z: Double) {
        self.x = x; self.y = y; self.z = z
    }
    func interpolated(to b: Self, t: Double) -> Self {
        .init(x + (b.x-x)*t, y + (b.y-y)*t, z + (b.z-z)*t)
    }
    var isFinite: Bool { x.isFinite && y.isFinite && z.isFinite }
}

public struct StrikeZone: Sendable {
    public var knee: Double
    public var backShoulder: Double
    public init(knee: Double, backShoulder: Double) {
        self.knee = knee; self.backShoulder = backShoulder
    }
    public var isValid: Bool {
        knee.isFinite && backShoulder.isFinite && knee > 0 && backShoulder > knee
    }
}

public enum PitchCall: String, Sendable { case ball = "BALL", strike = "STRIKE", uncertain = "UNCERTAIN" }
public enum ArcAssessment: String, Sendable {
    case legal = "Arc within limits", illegal = "Arc outside limits", unknown = "Arc unverified"
    public static func wbsc(apex: Double, error: Double) -> Self {
        guard apex.isFinite, error.isFinite, error >= 0 else { return .unknown }
        if apex + error < 1.83 || apex - error > 3.65 { return .illegal }
        if apex - error >= 1.83 && apex + error <= 3.65 { return .legal }
        return .unknown
    }
}

public struct PitchDecision: Sendable {
    public let call: PitchCall
    public let reason: String
}

/// Geometry for TAKEN pitches only. A caller must establish pitch legality,
/// no early ground/plate contact, complete coverage, and metric calibration.
/// This is not a ball detector or a monocular 3D reconstruction algorithm.
public enum PitchJudge {
    public static let plateWidth = 0.4318
    public static let plateDepth = 0.4318
    public static func evaluate(
        path: [Point3], zone: StrikeZone,
        radius: Double,
        positionError: Double, coverageVerified: Bool,
        arc: ArcAssessment, otherPitchRequirementsVerified: Bool,
        touchedGroundOrPlate: Bool = false
    ) -> PitchDecision {
        func result(_ call: PitchCall, _ reason: String) -> PitchDecision {
            .init(call: call, reason: reason)
        }
        guard zone.isValid, radius.isFinite, radius > 0,
              positionError.isFinite, positionError >= 0,
              path.count >= 2, path.allSatisfy(\.isFinite) else {
            return result(.uncertain, "Missing or invalid metric tracking data")
        }
        if touchedGroundOrPlate { return result(.ball, "Taken pitch touched ground or home plate") }
        if arc == .illegal { return result(.ball, "Taken pitch has an illegal arc") }
        guard arc == .legal, otherPitchRequirementsVerified else {
            return result(.uncertain, "Pitch legality has not been verified")
        }
        guard coverageVerified,
              path.first!.y <= -radius - positionError,
              path.last!.y >= plateDepth + radius + positionError,
              zip(path, path.dropFirst()).allSatisfy({ $0.y < $1.y }) else {
            return result(.uncertain, "Incomplete or interrupted track across home plate")
        }
        var distanceSquared = Double.infinity
        for (a, b) in zip(path, path.dropFirst()) {
            // Squared distance to a convex prism is convex along a segment.
            // Minimise continuously so the ball cannot skip the zone between frames.
            var low = 0.0, high = 1.0
            for _ in 0..<80 {
                let t1 = low + (high-low)/3, t2 = high - (high-low)/3
                if squaredDistance(a.interpolated(to: b, t: t1), zone) < squaredDistance(a.interpolated(to: b, t: t2), zone) {
                    high = t2
                } else { low = t1 }
            }
            distanceSquared = min(distanceSquared,
                squaredDistance(a, zone), squaredDistance(b, zone),
                squaredDistance(a.interpolated(to: b, t: (low+high)/2), zone))
        }
        let distance = sqrt(distanceSquared)
        if positionError <= radius && distance <= radius - positionError + 1e-9 {
            return result(.strike, "Ball intersects the zone over home plate")
        }
        if distance > radius + positionError + 1e-9 {
            return result(.ball, "Ball passes outside the zone over home plate")
        }
        return result(.uncertain, "Tracking uncertainty overlaps the zone boundary")
    }

    private static func squaredDistance(_ p: Point3, _ zone: StrikeZone) -> Double {
        let half = plateWidth/2
        let vertices = [(-half, 0.0), (half, 0.0), (half, half), (0.0, plateDepth), (-half, half)]
        var inside = true
        var horizontal = Double.infinity
        for i in vertices.indices {
            let a = vertices[i], b = vertices[(i+1) % vertices.count]
            let dx = b.0-a.0, dy = b.1-a.1
            if dx*(p.y-a.1) - dy*(p.x-a.0) < 0 { inside = false }
            let t = max(0, min(1, ((p.x-a.0)*dx + (p.y-a.1)*dy)/(dx*dx+dy*dy)))
            horizontal = min(horizontal, pow(p.x-a.0-t*dx, 2) + pow(p.y-a.1-t*dy, 2))
        }
        let vertical = max(zone.knee-p.z, p.z-zone.backShoulder, 0)
        return (inside ? 0 : horizontal) + vertical*vertical
    }
}
