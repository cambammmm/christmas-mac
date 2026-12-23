import SpriteKit

struct Opt {
    static let d = UserDefaults.standard
    static func on(_ k: String) -> Bool { d.object(forKey: k) as? Bool ?? true }
    static var amount: Int { d.object(forKey: "amount") as? Int ?? 1 }        // 0 light 1 normal 2 heavy
    static var colors: Int { d.object(forKey: "colors") as? Int ?? 0 }        // 0 cycle, then themes
}
let themes: [[(Int, Int, Int)]] = [
    [(150,214,255), (196,232,255), (120,190,255)],                              // ice
    [(255,92,182), (166,98,255), (84,180,255)],                                 // candy
    [(255,64,58), (66,214,96), (255,196,52), (72,146,255)],                     // classic
    [(255,206,120), (255,186,88), (255,222,160)] ]                              // warm
final class Flake { var n: SKSpriteNode; var x = CGFloat(0), y = CGFloat(0), v = CGFloat(0), s = CGFloat(0), ph = CGFloat(0), spin = CGFloat(0); init(_ n: SKSpriteNode) { self.n = n } }
final class Bit { let n: SKSpriteNode; var vx, vy, life, max, g: CGFloat; init(_ n: SKSpriteNode, _ vx: CGFloat, _ vy: CGFloat, _ life: CGFloat, _ g: CGFloat) { self.n = n; self.vx = vx; self.vy = vy; self.life = life; self.max = life; self.g = g } }
final class Gift { let n: SKSpriteNode; let tx: CGFloat; var vy = CGFloat(0), vx: CGFloat, landed = false, sq = CGFloat(0); init(_ n: SKSpriteNode, _ vx: CGFloat, _ tx: CGFloat) { self.n = n; self.vx = vx; self.tx = tx } }
func R(_ a: CGFloat, _ b: CGFloat) -> CGFloat { .random(in: a...b) }

/// Everything is stepped by hand (no SKActions), so it can also be fast-forwarded for test pictures.
final class Decor: SKScene {
    let top: CGFloat, dock: CGRect; var T = CGFloat(0), last: TimeInterval = 0
    var flakes: [Flake] = [], bits: [Bit] = [], gifts: [Gift] = []
    let cell: CGFloat = 4; var h: [CGFloat] = [], capH: [CGFloat] = []; let snow = SKShapeNode(), shade = SKShapeNode(); var redraw = CGFloat(0), lampKey = CGFloat(-1), ballsPainted = false
    struct Lamp { let body, glow: SKSpriteNode; let k: Int; let ph: CGFloat }
    var lamps: [Lamp] = []; let lights = SKNode(), treeN = SKNode(), santa = SKNode(), plough = SKNode(); var balls: [(SKSpriteNode, Int)] = [], starGlow = SKSpriteNode()
    var beacon = SKSpriteNode(), flash = SKSpriteNode(), sweeps: [SKSpriteNode] = [], deer: [SKSpriteNode] = [], santaX = CGFloat(-1), nextSanta = CGFloat(7), dropped = 0, giftK = 0, ploughX: CGFloat? = nil, nextPlough = CGFloat(Opt.d.object(forKey: "firstPlow") == nil ? 30 : Opt.d.double(forKey: "firstPlow")), treeX = CGFloat(0), spray = CGFloat(0), spark = CGFloat(0)
    let treeScale: CGFloat = 0.82

    init(size: CGSize, top: CGFloat, dock: CGRect) {
        self.top = top; self.dock = dock; super.init(size: size); backgroundColor = .clear; scaleMode = .resizeFill
        let n = max(8, Int(dock.width/cell)); h = (0..<n).map { i in let x = CGFloat(i)*4; return 13 + 2.6*sin(x/37) + 1.8*sin(x/17+2) + 1.6*sin(x/83+1) + R(-1.5, 1.5) }
        capH = (0..<n).map { i in let e = CGFloat(min(i, n-1-i))*cell; let x = CGFloat(i)*4; return (22 + 3*sin(x/41+1) + 2*sin(x/19))*min(1, sqrt(e/46)) + 0.4 }
        treeX = dock.maxX - max(70, dock.width*0.11)
        shade.strokeColor = .clear; shade.fillColor = SKColor(red: 0.70, green: 0.80, blue: 0.93, alpha: 1); shade.zPosition = 20; snow.strokeColor = .clear; snow.fillColor = SKColor(red: 0.985, green: 0.992, blue: 1, alpha: 1); snow.zPosition = 21; addChild(shade); addChild(snow)
        for _ in 0..<4 { settle() }
        buildLights(); buildTree(); buildSanta(); buildPlough(); plough.zPosition = 24; plough.isHidden = true; plough.setScale(0.8); addChild(plough); apply()
    }
    required init?(coder: NSCoder) { fatalError() }

    // MARK: build
    func garland(_ y: CGFloat, _ x0: CGFloat, _ x1: CGFloat, swag: CGFloat, sag: CGFloat, gap: CGFloat, size: CGFloat, group: SKNode) {
        let n = max(1, Int(((x1-x0)/swag).rounded())), w = (x1-x0)/CGFloat(n), path = CGMutablePath()
        for k in 0..<n { let a = x0 + CGFloat(k)*w; if k == 0 { path.move(to: P(a, y)) }; path.addQuadCurve(to: P(a+w, y), control: P(a+w/2, y-2*sag)) }
        let wire = SKShapeNode(path: path); wire.strokeColor = SKColor(red: 0.07, green: 0.20, blue: 0.14, alpha: 1); wire.lineWidth = 1.6; wire.zPosition = 30; group.addChild(wire)
        let m = max(1, Int((x1-x0)/gap))
        for j in 0..<m {
            let x = x0 + (CGFloat(j)+0.5)*(x1-x0)/CGFloat(m), u = ((x-x0)/w).truncatingRemainder(dividingBy: 1), yy = y - 4*sag*u*(1-u)
            let hang = SKNode(); hang.position = P(x, yy); hang.zRotation = R(-0.16, 0.16); hang.zPosition = 31
            let g = sprite(Art.glow, size*4.6, size*4.6); g.position = P(0, -size*0.75); g.blendMode = .add; g.colorBlendFactor = 1
            let b = sprite(Art.bulb, size, size*1.5); b.anchorPoint = P(0.5, 0.94); b.colorBlendFactor = 1; b.zPosition = 1; let c = sprite(Art.cap, size, size*1.5); c.anchorPoint = P(0.5, 0.94); c.zPosition = 2
            hang.addChild(g); hang.addChild(b); hang.addChild(c); group.addChild(hang); lamps.append(Lamp(body: b, glow: g, k: j, ph: R(0, 6.28)))
        }
    }
    func buildLights() {
        garland(size.height-top+1, 0, size.width, swag: 190, sag: 7, gap: 25, size: 9.5, group: lights)
        if dock.minY > 20 { garland(dock.minY+1, dock.minX+14, dock.maxX-14, swag: 120, sag: 3, gap: 25, size: 8, group: lights) }
        lights.zPosition = 0; addChild(lights)
    }
    func buildTree() {
        let t = sprite(Art.tree, 120, 170); t.anchorPoint = P(0.5, 0); treeN.addChild(t)
        for (x, y, k) in Art.baubles { let g = sprite(Art.glow, 24, 24); g.position = P(x-60, y); g.blendMode = .add; g.colorBlendFactor = 1; g.zPosition = 2; let b = sprite(Art.dot, 7.4, 7.4); b.position = g.position; b.colorBlendFactor = 1; b.zPosition = 3; treeN.addChild(g); treeN.addChild(b); balls.append((g, k)); balls.append((b, k)) }
        starGlow = sprite(Art.glow, 84, 84); starGlow.color = SKColor(red: 1, green: 0.82, blue: 0.3, alpha: 1); starGlow.colorBlendFactor = 1; starGlow.blendMode = .add; starGlow.position = P(0, 148); starGlow.zPosition = 4; treeN.addChild(starGlow)
        let s = sprite(Art.star, 40, 40); s.position = P(0, 148); s.zPosition = 5; treeN.addChild(s)
        treeN.setScale(treeScale); treeN.zPosition = 26; treeN.position = P(treeX, dock.minY+2); addChild(treeN)
        for (k, dx) in [(0, -41.0), (1, 34.0), (2, 52.0)] as [(Int, CGFloat)] { let g = Gift(sprite(Art.gifts[k], 26, 28), 0, treeX+dx); g.n.anchorPoint = P(0.5, 0); g.n.zPosition = 27; g.n.position = P(treeX+dx, dock.minY+3); g.landed = true; gifts.append(g); addChild(g.n) }; giftK = 3
    }
    func buildSanta() {
        let s = sprite(Art.sleigh, 110, 84); s.zPosition = 2; santa.addChild(s)
        for k in 0..<3 { let d = sprite(Art.deerPoses[0], 58, 56); d.position = P(104 + CGFloat(k)*50, -4); d.zPosition = 3 + CGFloat(k)*0.1; deer.append(d); santa.addChild(d) }
        let r = CGMutablePath(); r.move(to: P(30, 4)); r.addQuadCurve(to: P(104, 2), control: P(66, -6)); r.addQuadCurve(to: P(220, 0), control: P(160, -5)); let rope = SKShapeNode(path: r); rope.strokeColor = SKColor(red: 0.62, green: 0.14, blue: 0.14, alpha: 1); rope.lineWidth = 1.6; rope.zPosition = 3.6; santa.addChild(rope)
        let nose = sprite(Art.glow, 34, 34); nose.color = .red; nose.colorBlendFactor = 1; nose.blendMode = .add; nose.position = P(231, 5); nose.zPosition = 4; santa.addChild(nose); santa.isHidden = true; santa.zPosition = 40; addChild(santa)
    }
    func buildPlough() {      // origin is the ground under the middle of the truck
        let p = sprite(Art.plough, 116, 64); p.anchorPoint = P(0.5, 0.01); plough.addChild(p)
        beacon = sprite(Art.beacon, 9, 8.4); beacon.anchorPoint = P(0.5, 0); beacon.position = P(5, 55); beacon.colorBlendFactor = 1; beacon.zPosition = 1; plough.addChild(beacon)
        flash = sprite(Art.glow, 110, 110); flash.position = P(5, 59); flash.color = SKColor(red: 1, green: 0.58, blue: 0.08, alpha: 1); flash.colorBlendFactor = 1; flash.blendMode = .add; flash.zPosition = 2; plough.addChild(flash)
        for d in [0, CGFloat.pi] { let b = sprite(Art.beam, 74, 26); b.anchorPoint = P(0, 0.5); b.position = P(5, 59); b.zRotation = d; b.color = flash.color; b.colorBlendFactor = 1; b.blendMode = .add; b.zPosition = 2; plough.addChild(b); sweeps.append(b) }
        let h = sprite(Art.beam, 90, 34); h.anchorPoint = P(0, 0.5); h.position = P(28, 30); h.zRotation = -0.16; h.blendMode = .add; h.zPosition = 2; plough.addChild(h)
    }
    /// amber roof light: about 1.4 flashes a second, with a beam that sweeps left and right
    func beaconStep() {
        let u = (T*1.4).truncatingRemainder(dividingBy: 1), on = pow(max(0, sin(u * .pi)), 3), dir = Int(T*1.4) % 2
        beacon.color = SKColor(srgbRed: 1, green: 0.42 + 0.44*on, blue: 0.04 + 0.42*on, alpha: 1); flash.alpha = on; flash.setScale(0.7 + 0.4*on); for (k, b) in sweeps.enumerated() { b.alpha = k == dir ? on : on*0.25 }
    }
    func apply() {
        lights.isHidden = !Opt.on("lights"); treeN.isHidden = !Opt.on("tree"); gifts.forEach { $0.n.isHidden = !Opt.on("tree") }; snow.isHidden = !Opt.on("pile"); shade.isHidden = snow.isHidden
        let want = Opt.on("snow") ? Int(size.width*size.height/1_480_000*CGFloat([150, 330, 560][Opt.amount])) : 0
        while flakes.count > want { flakes.removeLast().n.removeFromParent() }
        while flakes.count < want { let f = Flake(SKSpriteNode()); addChild(f.n); flakes.append(f); reset(f, R(0, size.height)) }
    }
    func reset(_ f: Flake, _ y: CGFloat) {
        let big = R(0, 1) < 0.13, z = pow(R(0, 1), 2); f.s = big ? R(11, 20) : 2.8 + 4.6*z; f.v = big ? R(42, 66) : 34 + 62*z; f.n.texture = big ? Art.crystal : Art.flake; f.n.size = CGSize(width: f.s, height: f.s); f.n.alpha = big ? 0.92 : 0.55 + 0.4*z
        f.n.zPosition = z > 0.4 || big ? 45 : 10; f.x = R(-20, size.width+20); f.y = y; f.ph = R(0, 6.28); f.spin = big ? R(-0.9, 0.9) : 0
    }
    // MARK: snow on the Dock
    func settle() { let o = h; for i in h.indices { let a = o[max(0, i-1)], b = o[min(o.count-1, i+1)]; h[i] = min(capH[i], o[i] + (abs(a+b-2*o[i]) > 0.9 ? 0.2 : 0.004)*(a+b-2*o[i])) } }
    func nearTree(_ x: CGFloat) -> Bool { Opt.on("tree") && abs(x-treeX) < 66 }
    func level(_ x: CGFloat) -> CGFloat { let i = Int((x-dock.minX)/cell); return i >= 0 && i < h.count && Opt.on("pile") ? h[i] : 0 }
    func drawSnow() {
        func shape(_ lift: CGFloat) -> CGPath {
            let p = CGMutablePath(), y0 = dock.minY-2; p.move(to: P(dock.minX, y0)); var q = P(dock.minX, y0)
            for i in h.indices { let n = P(dock.minX+(CGFloat(i)+0.5)*cell, y0+max(0, h[i]+lift)); p.addQuadCurve(to: P((q.x+n.x)/2, (q.y+n.y)/2), control: q); q = n }
            p.addLine(to: P(dock.maxX, y0)); p.addQuadCurve(to: P(dock.minX, y0), control: P(dock.midX, y0-1.5)); p.closeSubpath(); return p
        }
        shade.path = shape(1.2); snow.path = shape(-0.4)
    }
    func puff(_ t: SKTexture, _ p: CGPoint, _ s: CGFloat, _ vx: CGFloat, _ vy: CGFloat, _ life: CGFloat, _ g: CGFloat, _ z: CGFloat, _ c: SKColor? = nil) {
        guard bits.count < 420 else { return }
        let n = sprite(t, s, s); n.position = p; n.zPosition = z; if let c { n.color = c; n.colorBlendFactor = 1; n.blendMode = .add }; addChild(n); bits.append(Bit(n, vx, vy, life, g))
    }
    // MARK: frame
    override func update(_ now: TimeInterval) { let dt = last == 0 ? 0 : min(0.05, now-last); last = now; step(CGFloat(dt)) }
    func step(_ dt: CGFloat) {
        guard dt > 0 else { return }; T += dt
        let wind = 9*sin(T*0.21) + 5*sin(T*0.53+1), pile = Opt.on("pile")
        for f in flakes {
            f.y -= f.v*dt; f.x += (wind + 13*sin(T*1.1+f.ph))*dt*(0.5+f.v/80); f.n.zRotation += f.spin*dt; f.n.position = P(f.x, f.y)
            if f.x > dock.minX, f.x < dock.maxX, f.y < dock.minY + level(f.x) {
                let i = Int((f.x-dock.minX)/cell)
                if pile { for (d, a) in [(-2, 0.18), (-1, 0.42), (0, 0.6), (1, 0.42), (2, 0.18)] as [(Int, CGFloat)] where h.indices.contains(i+d) { h[i+d] = min(capH[i+d], h[i+d] + 2*a*min(1.5, f.s/4)) } }
                reset(f, size.height+R(5, 60))
            } else if f.y < -20 { reset(f, size.height+R(5, 60)) }
        }
        redraw += dt; if redraw > (ploughX == nil ? 0.5 : 0.05) { redraw = 0; settle(); if pile { drawSnow() } }
        lightsStep(); santaStep(dt); ploughStep(dt); giftStep(dt)
        for b in bits { b.vy -= b.g*dt; b.n.position.x += b.vx*dt; b.n.position.y += b.vy*dt; b.life -= dt; b.n.alpha = min(1, max(0, b.life/b.max*1.6)) }
        bits.removeAll { b in let gone = b.life <= 0 || (b.g > 200 && b.vy < 0 && b.n.position.y < dock.minY); if gone { b.n.removeFromParent() }; return gone }
    }
    func lightsStep() {
        guard Opt.on("lights") || Opt.on("tree") else { return }
        var a = 0, b = 0, mixv = CGFloat(0); if Opt.colors == 0 { let c = T/26; a = Int(c) % 4; b = (a+1) % 4; mixv = max(0, min(1, (c-floor(c)-0.9)/0.1)) } else { a = Opt.colors-1; b = a }
        func col(_ k: Int) -> SKColor { let p = themes[a][k % themes[a].count], q = themes[b][k % themes[b].count]; func m(_ x: Int, _ y: Int) -> CGFloat { (CGFloat(x)*(1-mixv)+CGFloat(y)*mixv)/255 }; return SKColor(srgbRed: m(p.0,q.0), green: m(p.1,q.1), blue: m(p.2,q.2), alpha: 1) }
        let key = CGFloat(a*10) + mixv, paint = key != lampKey; lampKey = key; let cs = paint ? (0..<12).map(col) : []   // recolour only while the theme is changing
        for l in lamps { let br = 0.70 + 0.30*sin(T*1.7 + CGFloat(l.k % 3)*2.09 + l.ph*0.12); if paint { l.body.color = cs[l.k % 12]; l.glow.color = cs[l.k % 12] }; l.glow.alpha = br; l.body.alpha = 0.72+0.28*br }
        if !ballsPainted { ballsPainted = true; let pal = themes[2].map { SKColor(srgbRed: CGFloat($0.0)/255, green: CGFloat($0.1)/255, blue: CGFloat($0.2)/255, alpha: 1) }; balls.forEach { $0.0.color = pal[$0.1] } }
        for (i, b) in balls.enumerated() { b.0.alpha = i % 2 == 0 ? 0.45+0.4*sin(T*2.1+CGFloat(b.1)*1.57) : 1 }; starGlow.alpha = 0.75+0.2*sin(T*2.4)
    }
    func callSanta() { nextSanta = T }
    func santaStep(_ dt: CGFloat) {
        if santa.isHidden { if Opt.on("santa"), T >= nextSanta { santa.isHidden = false; santaX = -300; dropped = 0; santa.setScale(max(0.75, min(1.05, size.width/1700))) } else { return } }
        santaX += dt*max(118, size.width/12); let y = size.height*0.60 + 26*sin(santaX/210) + 4*sin(T*5); santa.position = P(santaX, y); santa.zRotation = 0.10*cos(santaX/210)*0.8 - 0.02
        for (k, d) in deer.enumerated() { let ph = (T*2.1 + CGFloat(k)*0.21).truncatingRemainder(dividingBy: 1); d.texture = (k == 2 ? Art.rudolphPoses : Art.deerPoses)[Int(ph*8) % 8]; d.position.y = -4 + 2.6*sin(ph*6.28) }
        spark += dt; while spark > 0.022 { spark -= 0.022; puff(Art.dot, P(santaX-50+R(-8, 4), y-32+R(-5, 5)), R(2, 4.4), R(-34, -8), R(-16, 8), R(1, 2.1), 10, 39, SKColor(red: 1, green: R(0.74, 0.92), blue: 0.42, alpha: 1)) }
        if Opt.on("tree"), dropped < 3, santaX > treeX - 210 + CGFloat(dropped)*62 { drop(P(santaX-30, y-10)); dropped += 1 }
        if santaX > size.width+260 { santa.isHidden = true; nextSanta = T + R(55, 85) }
    }
    func drop(_ p: CGPoint) {
        let slots: [CGFloat] = [-62, 20, -24, 70, -46, 42, 6, 57], g = Gift(sprite(Art.gifts[giftK % 5], 26, 28), 0, treeX + slots[giftK % 8]); giftK += 1; g.n.anchorPoint = P(0.5, 0); g.n.position = p; g.n.zPosition = 27 + CGFloat(giftK % 50)*0.01; addChild(g.n); gifts.append(g)
        g.vx = (g.tx-p.x)/max(0.5, sqrt(2*max(10, p.y-dock.minY)/420)); if gifts.count > 9 { gifts.removeFirst().n.removeFromParent() }
    }
    func giftStep(_ dt: CGFloat) {
        let floorY = dock.minY+3
        for g in gifts {
            if !g.landed { g.vy -= 420*dt; g.n.position.x += g.vx*dt; g.n.position.y += g.vy*dt; g.n.zRotation = 0.35*sin(T*5+g.tx)*min(1, max(0, (g.n.position.y-floorY)/120))
                if g.n.position.y <= floorY { g.n.position = P(g.tx, floorY); g.n.zRotation = R(-0.06, 0.06); g.landed = true; g.sq = 1; for _ in 0..<14 { puff(Art.dot, P(g.tx+R(-12, 12), floorY+4), R(2, 5), R(-70, 70), R(30, 110), 0.9, 300, 28) } } }
            else if g.sq > 0 { g.sq = max(0, g.sq-dt*2.6); let k = 0.24*g.sq*sin(g.sq*9); g.n.yScale = 1-k; g.n.xScale = 1+k*0.7 }
        }
    }
    func callPlough() { nextPlough = T }
    func ploughStep(_ dt: CGFloat) {
        if ploughX == nil { let mean = h.reduce(0, +)/CGFloat(h.count); if Opt.on("pile"), T >= nextPlough, mean > 5 { ploughX = dock.minX-12; plough.isHidden = false } else { return } }
        let x = ploughX! + dt*98; ploughX = x; let i = Int((x-dock.minX)/cell); beaconStep(); plough.position = P(x-34, dock.minY-1 + 0.7*abs(sin(T*13))); plough.zRotation = 0.008*sin(T*11); plough.alpha = min(1, max(0, min((x-dock.minX+20)/24, (dock.maxX+40-x)/40)))
        var took = CGFloat(0); for j in (i-3)...(i+4) where h.indices.contains(j) && !nearTree(dock.minX+CGFloat(j)*cell) && h[j] > 1.6 { took += h[j]-1.6; h[j] = 1.6 }
        spray += min(5, took*0.5) + (level(x+18) > 3 ? dt*70 : 0); while spray > 1 { spray -= 1; puff(Art.dot, P(x+R(0, 12), dock.minY+R(4, 14)), R(2.4, 6.4), R(-190, -50), R(70, 185), R(0.9, 1.5), 270, 23) }
        if x > dock.maxX+40 { ploughX = nil; plough.isHidden = true; nextPlough = T + 48 }
    }
}
