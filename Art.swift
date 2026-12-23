import AppKit
import SpriteKit

typealias C = CGContext
func rgb(_ r: Int, _ g: Int, _ b: Int, _ a: CGFloat = 1) -> CGColor { CGColor(srgbRed: CGFloat(r)/255, green: CGFloat(g)/255, blue: CGFloat(b)/255, alpha: a) }
/// Draw at 3x so everything is sharp on Retina.
func tex(_ w: CGFloat, _ h: CGFloat, _ draw: (C) -> Void) -> SKTexture {
    let s: CGFloat = 3
    let c = CGContext(data: nil, width: Int(w*s), height: Int(h*s), bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.scaleBy(x: s, y: s); c.setLineCap(.round); c.setLineJoin(.round); draw(c)
    let t = SKTexture(cgImage: c.makeImage()!); t.filteringMode = .linear; return t
}
func sprite(_ t: SKTexture, _ w: CGFloat, _ h: CGFloat) -> SKSpriteNode { let s = SKSpriteNode(texture: t); s.size = CGSize(width: w, height: h); return s }
func P(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }
extension CGContext {
    func poly(_ p: [CGPoint], _ c: CGColor) { beginPath(); addLines(between: p); closePath(); setFillColor(c); fillPath() }
    func oval(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat, _ c: CGColor) { setFillColor(c); fillEllipse(in: CGRect(x: x-rx, y: y-ry, width: 2*rx, height: 2*ry)) }
    func line(_ p: [CGPoint], _ w: CGFloat, _ c: CGColor) { beginPath(); addLines(between: p); setLineWidth(w); setStrokeColor(c); strokePath() }
    func curve(_ a: CGPoint, _ c1: CGPoint, _ c2: CGPoint, _ b: CGPoint, _ w: CGFloat, _ c: CGColor) { beginPath(); move(to: a); addCurve(to: b, control1: c1, control2: c2); setLineWidth(w); setStrokeColor(c); strokePath() }
    func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat, _ c: CGColor) { addPath(CGPath(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerWidth: r, cornerHeight: r, transform: nil)); setFillColor(c); fillPath() }
    func radial(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ stops: [(CGFloat, CGColor)]) {
        let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!, colors: stops.map { $0.1 } as CFArray, locations: stops.map { $0.0 })!
        drawRadialGradient(g, startCenter: P(x, y), startRadius: 0, endCenter: P(x, y), endRadius: r, options: [])
    }
    func star(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ c: CGColor) {
        poly((0..<10).map { k in let a = CGFloat(k) * .pi/5 + .pi/2, q = k % 2 == 0 ? r : r*0.46; return P(x + cos(a)*q, y + sin(a)*q) }, c)
    }
}
enum Art {
    static let glow = tex(64, 64) { $0.radial(32, 32, 32, [(0, rgb(255,255,255,0.85)), (0.18, rgb(255,255,255,0.42)), (0.5, rgb(255,255,255,0.10)), (1, rgb(255,255,255,0))]) }
    static let dot = tex(16, 16) { $0.radial(8, 8, 8, [(0, rgb(255,255,255)), (0.55, rgb(255,255,255,0.95)), (1, rgb(255,255,255,0))]) }
    static let flake = tex(16, 16) { $0.radial(8, 8, 8, [(0, rgb(255,255,255)), (0.6, rgb(252,254,255)), (0.74, rgb(150,176,212,0.6)), (1, rgb(120,150,195,0))]) }   // soft blue rim so it shows on light wallpapers
    static let crystal = tex(32, 32) { c in
        c.setShadow(offset: .zero, blur: 5, color: rgb(84,118,172,0.85))
        for k in 0..<6 {
            let a = CGFloat(k) * .pi/3, d = P(cos(a), sin(a)); c.line([P(16,16), P(16+d.x*13, 16+d.y*13)], 2.2, rgb(255,255,255))
            for s in [-1.0, 1.0] as [CGFloat] { let b = a + s*0.8; c.line([P(16+d.x*8, 16+d.y*8), P(16+d.x*8+cos(b)*5, 16+d.y*8+sin(b)*5)], 1.8, rgb(255,255,255)) }
        }
    }
    // greyscale bulb, tinted per colour; hangs from its top edge
    static let bulb = tex(12, 18) { c in
        c.beginPath(); c.move(to: P(6, 0.5)); c.addCurve(to: P(3.6, 13.5), control1: P(1, 4), control2: P(0.4, 10.5)); c.addLine(to: P(8.4, 13.5)); c.addCurve(to: P(6, 0.5), control1: P(11.6, 10.5), control2: P(11, 4)); c.closePath(); c.clip()
        c.radial(5.6, 8.6, 9, [(0, rgb(255,255,255)), (0.45, rgb(244,244,244)), (1, rgb(180,180,180))])
    }
    static let cap = tex(12, 18) { c in c.box(3.6, 12.8, 4.8, 4.6, 1.2, rgb(26,74,48)); c.oval(4.4, 9, 0.9, 2.2, rgb(255,255,255,0.85)) }

    static let tree = tex(120, 170) { c in
        c.box(53, 10, 14, 20, 2, rgb(112,70,38)); c.poly([P(42,20), P(78,20), P(73,3), P(47,3)], rgb(204,38,44)); c.box(40, 17, 40, 6, 2, rgb(228,62,62))
        let tiers: [(CGFloat, CGFloat, CGFloat)] = [(24,54,50), (47,45,46), (69,36,42), (90,27,38), (110,18,34)]   // base y, half width, height
        for (n, t) in tiers.enumerated() {
            let (y, w, h) = t, m: CGFloat = 60
            let body = CGMutablePath(); body.move(to: P(m, y+h)); body.addQuadCurve(to: P(m+w, y), control: P(m+w*0.36, y+h*0.42)); body.addQuadCurve(to: P(m-w, y), control: P(m, y-9)); body.addQuadCurve(to: P(m, y+h), control: P(m-w*0.36, y+h*0.42)); body.closeSubpath()
            c.saveGState(); c.addPath(body); c.clip()
            let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!, colors: [rgb(64+n*7,188+n*6,92), rgb(18,112+n*6,62)] as CFArray, locations: [0,1])!
            c.drawLinearGradient(g, start: P(m-w, y), end: P(m+w, y), options: []); c.restoreGState()
            c.beginPath(); c.move(to: P(m-w, y)); c.addQuadCurve(to: P(m+w, y), control: P(m, y-9)); c.setLineWidth(4.2); c.setStrokeColor(rgb(250,253,255)); c.strokePath()
        }
    }
    static let baubles: [(CGFloat, CGFloat, Int)] = [(38,31,0),(58,28,1),(80,32,2),(47,42,3),(72,44,0),(42,54,2),(62,51,1),(79,55,3),(52,65,0),(69,66,2),(47,76,1),(63,74,3),(74,78,0),(56,88,2),(66,96,1),(51,98,3),(60,109,0),(56,121,2),(66,118,3)]
    static let star = tex(40, 40) { c in c.star(20, 20, 12, rgb(255,206,54)); c.star(20, 20.5, 7, rgb(255,238,150)) }

    static func gift(_ k: Int) -> SKTexture {
        let box = [rgb(222,48,48), rgb(48,166,84), rgb(58,124,224), rgb(246,158,38), rgb(150,84,212)][k % 5], rib = [rgb(255,214,84), rgb(238,58,62), rgb(255,255,255), rgb(216,44,48), rgb(255,214,84)][k % 5]
        return tex(26, 28) { c in
            c.box(2, 1, 22, 17, 1.6, box); c.box(1, 15, 24, 5.4, 1.4, box); c.box(1, 14.2, 24, 1.2, 0, rgb(0,0,0,0.16)); c.box(11, 1, 4, 19.4, 0, rib)
            for s in [-1.0, 1.0] as [CGFloat] { c.beginPath(); c.move(to: P(13,20)); c.addCurve(to: P(13,20), control1: P(13+s*13,30), control2: P(13+s*13,17)); c.setFillColor(rib); c.fillPath() }
        }
    }
    static let gifts = (0..<5).map { gift($0) }

    static let sleigh = tex(110, 84) { c in
        let red = rgb(214,34,38), dark = rgb(166,20,28), gold = rgb(255,200,60)
        // runners
        c.curve(P(8,14), P(2,8), P(10,5), P(22,5), 3.2, gold); c.line([P(22,5), P(88,5)], 3.2, gold); c.curve(P(88,5), P(102,5), P(107,12), P(100,18), 3.2, gold)
        for x in [30.0, 54, 76] as [CGFloat] { c.line([P(x,6), P(x+2,20)], 2.6, gold) }
        // sack and presents
        c.oval(28, 45, 20, 19, rgb(236,140,34)); c.oval(24, 49, 9, 9, rgb(250,170,66)); c.box(14, 55, 14, 13, 2, rgb(60,140,226)); c.box(28, 57, 13, 12, 2, rgb(60,172,88)); c.line([P(21,55), P(21,68)], 2.4, rgb(255,255,255)); c.line([P(34.5,57), P(34.5,69)], 2.4, rgb(255,214,84))
        // santa
        c.beginPath(); c.move(to: P(42,30)); c.addCurve(to: P(56,58), control1: P(40,48), control2: P(46,58)); c.addCurve(to: P(76,30), control1: P(70,58), control2: P(76,46)); c.closePath(); c.setFillColor(rgb(228,42,44)); c.fillPath()
        c.line([P(62,47), P(74,42), P(84,44)], 7, rgb(228,42,44)); c.oval(85, 44.5, 3.8, 3.8, rgb(255,255,255))
        c.oval(59, 61, 10.5, 10.5, rgb(255,214,184)); c.beginPath(); c.move(to: P(49.5,62)); c.addCurve(to: P(63,45), control1: P(47,50), control2: P(54,44)); c.addCurve(to: P(70,60), control1: P(71,46), control2: P(72,54)); c.addCurve(to: P(49.5,62), control1: P(65,54), control2: P(56,56)); c.setFillColor(rgb(255,255,255)); c.fillPath()
        c.oval(64.5, 63.5, 1.3, 1.6, rgb(40,30,34)); c.oval(69, 60.5, 2.3, 2.1, rgb(244,150,130))
        c.beginPath(); c.move(to: P(49,67)); c.addCurve(to: P(40,74), control1: P(50,82), control2: P(44,82)); c.addCurve(to: P(69,68), control1: P(52,84), control2: P(68,82)); c.closePath(); c.setFillColor(red); c.fillPath()
        c.line([P(49.5,67.5), P(69,69)], 5.4, rgb(255,255,255)); c.oval(39.5, 73, 4, 4, rgb(255,255,255))
        // body of the sleigh
        c.beginPath(); c.move(to: P(6,48)); c.addCurve(to: P(16,18), control1: P(8,36), control2: P(8,20)); c.addLine(to: P(86,18)); c.addCurve(to: P(100,40), control1: P(98,20), control2: P(103,30)); c.addCurve(to: P(74,34), control1: P(92,34), control2: P(84,34)); c.addCurve(to: P(6,48), control1: P(44,34), control2: P(24,34)); c.closePath(); c.setFillColor(red); c.fillPath()
        c.beginPath(); c.move(to: P(13,23)); c.addCurve(to: P(16,18), control1: P(13,20), control2: P(14,18)); c.addLine(to: P(86,18)); c.addCurve(to: P(95,24), control1: P(91,18.6), control2: P(94,21)); c.closePath(); c.setFillColor(dark); c.fillPath()
        c.curve(P(6,48), P(24,34), P(44,34), P(74,34), 3, gold); c.curve(P(74,34), P(84,34), P(92,34), P(100,40), 3, gold); c.curve(P(38,26), P(46,33), P(54,20), P(64,28), 2, gold)
    }
    /// pose 0...1 through one gallop
    static func deer(_ ph: CGFloat, _ red: Bool) -> SKTexture { tex(58, 56) { c in
        let fur = rgb(176,108,56), dark = rgb(128,74,38), cream = rgb(238,208,166), a = sin(ph*2 * .pi)
        for (x, s, col) in [(17.0, 1.0, dark), (36.0, -1.0, dark), (20.0, -1.0, fur), (39.0, 1.0, fur)] as [(CGFloat, CGFloat, CGColor)] {
            let k = a*s*7; c.line([P(x,20), P(x+k*0.7,12), P(x+k*1.25-1.5,4)], 3, col); c.line([P(x+k*1.25-1.5,4.4), P(x+k*1.25-1.5,3)], 3.4, rgb(66,42,30))
        }
        c.oval(28, 22, 16, 8.6, fur); c.oval(27, 18.5, 11, 4, cream); c.poly([P(12,27), P(6,31), P(11,21)], cream)
        c.line([P(39,25), P(44,35)], 9, fur); c.oval(47, 38, 7.4, 5.6, fur); c.oval(52.4, 36.4, 4, 3.4, cream); c.poly([P(43,42), P(37,45), P(42,38)], dark)
        c.oval(48.6, 40, 1.2, 1.5, rgb(30,20,20)); c.oval(56, 37.2, red ? 2 : 1.6, red ? 2 : 1.6, red ? rgb(255,34,34) : rgb(50,30,26))
        for d in [0.0, 4.5] as [CGFloat] { c.line([P(43+d,43), P(41+d,49), P(44+d,54)], 1.9, dark); c.line([P(41.4+d,48), P(37.6+d,52)], 1.7, dark) }
        c.line([P(39.5,31), P(46,27)], 2.6, rgb(210,36,42)); c.oval(43.5, 26.6, 1.7, 1.7, rgb(255,208,70)); c.line([P(24,30), P(25,14)], 2.4, rgb(210,36,42))
    } }
    static let deerPoses = (0..<8).map { deer(CGFloat($0)/8, false) }, rudolphPoses = (0..<8).map { deer(CGFloat($0)/8, true) }

    /// snow plough truck, facing right. The amber light on the roof is added in the scene so it can flash
    static let plough = tex(116, 64) { c in
        let y = rgb(255,186,32), yd = rgb(222,142,16), ink = rgb(38,42,52), steel = rgb(120,128,142)
        // chassis and salt hopper
        c.box(8, 12, 78, 7, 2, ink); c.poly([P(8,42), P(48,42), P(44,19), P(14,19)], rgb(214,58,40)); c.poly([P(8,42), P(48,42), P(47,37), P(9.4,37)], rgb(240,88,62))
        c.beginPath(); c.move(to: P(10,42)); c.addCurve(to: P(46,42), control1: P(18,52), control2: P(37,51)); c.closePath(); c.setFillColor(rgb(244,248,253)); c.fillPath()
        for x in [20.0, 28, 36] as [CGFloat] { c.line([P(x,36), P(x+0.4,22)], 1.6, rgb(168,38,28)) }
        // cab and bonnet
        c.box(50, 18, 24, 34, 4, y); c.box(66, 18, 21, 19, 4, y); c.box(50, 18, 37, 6, 2, yd); c.box(48, 50, 28, 3.4, 1.7, yd)
        c.poly([P(56,48), P(70,48), P(73,37), P(56,37)], rgb(150,212,246)); c.poly([P(59,48), P(63,48), P(59,37), P(56,37), P(56,41)], rgb(224,244,255,0.85)); c.line([P(56,34), P(56,24)], 1.1, yd); c.line([P(59,32.5), P(62.5,32.5)], 1.6, ink)
        c.oval(85, 31, 2.6, 3.4, rgb(255,250,214)); for k in 0..<3 { c.line([P(80, 27-CGFloat(k)*2.2), P(86, 27-CGFloat(k)*2.2)], 1, yd) }
        // hazard stripe
        c.saveGState(); c.clip(to: CGRect(x: 9, y: 13, width: 40, height: 5)); c.setFillColor(rgb(255,206,60)); c.fill(CGRect(x: 9, y: 13, width: 40, height: 5)); for k in 0..<6 { let x = 8 + CGFloat(k)*8; c.poly([P(x,12), P(x+4,12), P(x+8,19), P(x+4,19)], ink) }; c.restoreGState()
        // wheels
        for x in [21.0, 37, 72] as [CGFloat] { c.oval(x, 9.4, 8.6, 8.6, rgb(26,28,34)); c.oval(x, 9.4, 4.3, 4.3, rgb(196,202,212)); c.oval(x, 9.4, 1.7, 1.7, steel) }
        // arms and blade
        c.line([P(84,17), P(97,12)], 3.4, steel); c.line([P(86,24), P(97,19)], 2.4, steel)
        c.beginPath(); c.move(to: P(95,1)); c.addCurve(to: P(100,31), control1: P(92,12), control2: P(92,23)); c.addLine(to: P(105,31)); c.addCurve(to: P(110,1), control1: P(98,22), control2: P(99,10)); c.closePath(); c.setFillColor(rgb(236,72,40)); c.fillPath()
        c.curve(P(105,30), P(98,21), P(99,10), P(109,2), 1.6, rgb(255,150,112)); c.line([P(95,1.6), P(111,1.6)], 2.6, rgb(206,212,222))
        // light base
        c.box(57, 53, 12, 2.4, 1, ink)
    }
    static let beacon = tex(14, 12) { c in c.beginPath(); c.move(to: P(2,0)); c.addLine(to: P(2,5)); c.addCurve(to: P(12,5), control1: P(2,12), control2: P(12,12)); c.addLine(to: P(12,0)); c.closePath(); c.setFillColor(rgb(255,255,255)); c.fillPath() }
    /// soft beam, brightest at the left end
    static let beam = tex(90, 40) { c in
        c.saveGState(); c.beginPath(); c.move(to: P(0,22)); c.addLine(to: P(90,38)); c.addLine(to: P(90,2)); c.addLine(to: P(0,18)); c.closePath(); c.clip(); c.radial(0, 20, 90, [(0, rgb(255,244,200,0.62)), (0.5, rgb(255,244,200,0.18)), (1, rgb(255,244,200,0))]); c.restoreGState()
    }
}
