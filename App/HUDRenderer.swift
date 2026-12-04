import UIKit

/// A diagnostic panel, not an optically registered field overlay.
@MainActor
enum HUDRenderer {
    static func render(zone: StrikeZone, ballSize: SoftballSize, lateral: Double, height: Double, decision: PitchDecision) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: .init(width: 600, height: 600), format: format).image { renderer in
            let c = renderer.cgContext
            UIColor.black.setFill(); c.fill(CGRect(x: 0, y: 0, width: 600, height: 600))
            func text(_ value: String, y: CGFloat, size: CGFloat, color: UIColor) {
                let style = NSMutableParagraphStyle(); style.alignment = .center
                (value as NSString).draw(in: CGRect(x: 16, y: y, width: 568, height: 54), withAttributes: [
                    .font: UIFont.boldSystemFont(ofSize: size), .foregroundColor: color, .paragraphStyle: style])
            }
            text("SIMULATION · NOT A LIVE CALL", y: 20, size: 22, color: .systemOrange)
            text("\(ballSize.rawValue)-INCH CIRCUMFERENCE", y: 76, size: 20, color: .lightGray)
            let scale = 210.0
            let rect = CGRect(x: 300 - 0.2159*scale, y: 480-zone.backShoulder*scale,
                              width: 0.4318*scale, height: (zone.backShoulder-zone.knee)*scale)
            c.setStrokeColor(UIColor.systemMint.cgColor); c.setLineWidth(3); c.stroke(rect)
            let radius = ballSize.radiusMetres*scale
            c.setFillColor(UIColor.white.cgColor)
            c.fillEllipse(in: CGRect(x: 300+lateral*scale-radius, y: 480-height*scale-radius, width: radius*2, height: radius*2))
            text(decision.call.rawValue, y: 492, size: 36, color: .systemMint)
            text("ZONE DIAGRAM · NO FIELD ALIGNMENT", y: 555, size: 18, color: .lightGray)
        }
    }
}
