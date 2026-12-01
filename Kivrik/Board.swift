import UIKit

/// Çit + bahçe + elma + yılan çizimi. Ölçüler "nokta" (pt) cinsindendir.
final class Board {
    private let ink: Ink

    private let cInk = Pal.INK
    private let cCream = Pal.CREAM
    private let cGrass1 = Pal.c("#8ee052")
    private let cGrass2 = Pal.c("#7cd142")
    private let cWood = Pal.c("#b87433")
    private let cWater = Pal.c("#60a5fa")

    init(ink: Ink) { self.ink = ink }

    private func lerpCoord(_ prev: Int, _ curr: Int, _ t: CGFloat) -> CGFloat {
        abs(CGFloat(curr - prev)) > 1.5 ? CGFloat(curr) : CGFloat(prev) + CGFloat(curr - prev) * t
    }

    // MARK: arka plan (çit + zemin) — her karede doğrudan çizilir

    private func drawBackground(_ c: Canvas, _ g: Game, _ size: CGFloat, _ fencePad: CGFloat, _ cell: CGFloat, _ boardSize: CGFloat) {
        let gd = g.st.theme()
        let iceFence = gd == "ice" && g.canWrap()
        let base: UIColor = iceFence ? Pal.c("#f8fafc") : (g.canWrap() ? cWater : (gd == "ice" ? Pal.c("#e2e8f0") : cWood))
        ink.fillRect(c, 0, 0, size, size, base)
        if iceFence {
            let th = max(2.5, fencePad * 0.22)
            let bp = Pal.c("#38bdf8")
            ink.fillRect(c, 0, 0, size, th, bp); ink.fillRect(c, 0, size - th, size, size, bp)
            ink.fillRect(c, 0, 0, th, size, bp); ink.fillRect(c, size - th, 0, size, size, bp)
        }

        let plank = size / 12
        for i in 1..<12 {
            let p = CGFloat(i) * plank
            ink.line(c, p, 0, p, fencePad, cInk, 2.5)
            ink.line(c, p, size - fencePad, p, size, cInk, 2.5)
            ink.line(c, 0, p, fencePad, p, cInk, 2.5)
            ink.line(c, size - fencePad, p, size, p, cInk, 2.5)
        }

        let c1: UIColor, c2: UIColor
        switch gd {
        case "ice": c1 = Pal.c("#dbeafe"); c2 = Pal.c("#bfdbfe")
        case "lava": c1 = Pal.c("#57534e"); c2 = Pal.c("#44403c")
        case "cave": c1 = Pal.c("#44403c"); c2 = Pal.c("#3a3633")
        case "stone": c1 = Pal.c("#86d055"); c2 = Pal.c("#76c04a")
        default: c1 = cGrass1; c2 = cGrass2
        }
        c.saveGState()
        c.translateBy(x: fencePad, y: fencePad)
        for y in 0..<g.gridSize {
            for x in 0..<g.gridSize {
                let fx = CGFloat(x) * cell, fy = CGFloat(y) * cell
                ink.fillRect(c, fx, fy, fx + cell + 0.6, fy + cell + 0.6, (x + y) % 2 == 0 ? c1 : c2)
            }
        }
        ink.strokeRect(c, 0, 0, boardSize, boardSize, cInk, 3.5)
        c.restoreGState()
        g.bgDirty = false
    }

    // MARK: ana çizim

    func draw(_ c: Canvas, _ g: Game, _ st: GameState, _ size: CGFloat, _ now: Int) {
        let fencePad = max(12, floor(size * 0.036))
        let boardSize = size - fencePad * 2
        let cell = boardSize / CGFloat(g.gridSize)
        let interp = g.interp()

        c.saveGState()
        if g.screenShake > 0.2 {
            c.translateBy(x: (CGFloat.random(in: 0..<1) - 0.5) * g.screenShake, y: (CGFloat.random(in: 0..<1) - 0.5) * g.screenShake)
        }

        drawBackground(c, g, size, fencePad, cell, boardSize)

        c.saveGState()
        c.translateBy(x: fencePad, y: fencePad)

        let magLvl = g.lvl("magnet")
        let snake = g.snake
        let prev = g.prevSnake

        // Mıknatıs halkası
        if magLvl > 0 && !snake.isEmpty && g.mode == .playing {
            let h = snake[0]
            let ph = prev.first ?? h
            let hx = (lerpCoord(ph.x, h.x, interp) + 0.5) * cell
            let hy = (lerpCoord(ph.y, h.y, interp) + 0.5) * cell
            let r = g.magnetRadius() * cell
            let phase = (CGFloat(now) * 0.04).truncatingRemainder(dividingBy: 14)
            ink.strokeCircle(c, hx, hy, r, Pal.a(.white, 0.55), 2.5, dash: [7, 7], phase: phase)
        }

        var magHx: CGFloat = 0, magHy: CGFloat = 0
        var magOn = false
        if magLvl > 0 && !snake.isEmpty {
            let h0 = snake[0]
            let p0 = prev.first ?? h0
            magHx = (lerpCoord(p0.x, h0.x, interp) + 0.5) * cell
            magHy = (lerpCoord(p0.y, h0.y, interp) + 0.5) * cell
            magOn = true
        }

        drawGround(c, g, cell, now)

        for a in g.apples { drawApple(c, a, cell, now, magOn, magHx, magHy) }

        drawSnake(c, g, interp, cell, now)

        if g.mech("cave") { drawDarkness(c, g, interp, cell, boardSize) }

        // Yıldırımlar
        for b in g.bolts {
            let al = max(0, b.life)
            let path = CGMutablePath()
            for (i, p) in b.pts.enumerated() {
                let pt = CGPoint(x: p.x * cell, y: p.y * cell)
                if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
            }
            ink.strokePath(c, path, Pal.a(cInk, al), 9, round: true)
            ink.strokePath(c, path, Pal.a(Pal.c("#fde047"), al), 4.5, round: true)
            ink.strokePath(c, path, Pal.a(.white, al), 1.8, round: true)
        }

        // Parçacıklar
        for p in g.particles {
            let al = max(0, p.life)
            let rr = max(1, p.r * p.life)
            ink.fillCircle(c, p.x * cell, p.y * cell, rr, Pal.a(p.color, al))
            if p.stroke { ink.strokeCircle(c, p.x * cell, p.y * cell, rr, Pal.a(cInk, al), 2) }
        }

        // Uçan metinler
        for ft in g.floatTexts {
            let al = max(0, min(1, ft.life))
            let x = ft.x * cell
            let y = ft.y * cell
            if al < 0.97 {
                c.layerAlpha(al) { ink.rich(c, ft.text, x, y, ft.size, ft.color, 5) }
            } else {
                ink.rich(c, ft.text, x, y, ft.size, ft.color, 5)
            }
        }

        if Prestige.hasStones(st) {
            let bs = max(11, floor(boardSize / 34))
            let icon = st.chaos ? "🌀" : { () -> String in
                switch g.garden { case "cave": return "🕳"; case "lava": return "🌋"; case "ice": return "🧊"; default: return "🪨" }
            }()
            let mult = (Prestige.gardenMult(st) * 100).rounded() / 100
            let s = "\(icon) ELMALAR ×\(mult)"
            ink.rich(c, s, boardSize - ink.richWidth(s, bs) / 2 - bs * 0.6, bs * 1.1, bs, cCream, 4)
        }

        if g.mode == .bonked {
            drawBonk(c, CGFloat(g.bonkX) * cell + cell * 0.5, CGFloat(g.bonkY) * cell + cell * 0.5, boardSize, g.bonkWord, now)
        }

        if g.mode == .ready || g.mode == .paused {
            let big = max(14, floor(boardSize / 24))
            let small = max(12, floor(boardSize / 30))
            let msg = g.mode == .ready ? "Başlamak için yön tuşuna bas!" : "⏸ Devam için kaydır veya tuşa bas!"
            ink.rich(c, msg, boardSize / 2, boardSize * 0.2, big, cCream, 6)
            if g.mode == .ready && !g.lastRunMsg.isEmpty { ink.rich(c, g.lastRunMsg, boardSize / 2, boardSize * 0.28, small, Pal.c("#fde68a"), 5) }
            if g.mode == .ready && !g.recordMsg.isEmpty { ink.rich(c, g.recordMsg, boardSize / 2, boardSize * 0.35, small + 2, Pal.c("#facc15"), 5) }
            if g.mode == .ready && !st.swipeUsed {
                ink.rich(c, "Ekranda parmağını kaydırarak da yönlendir!", boardSize / 2, boardSize * 0.7, small, cCream, 5)
                drawSwipeHint(c, now, boardSize)
            }
        }
        c.restoreGState()
        c.restoreGState()
    }

    // MARK: zemin katmanı

    /// Buz, taş, lav ve kristaller (elmaların altında).
    private func drawGround(_ c: Canvas, _ g: Game, _ cell: CGFloat, _ now: Int) {
        if !g.iceCells.isEmpty {
            let f = Pal.a(Pal.c("#e0f2fe"), 0.85)
            let hi = Pal.a(.white, 0.9)
            for k in g.iceCells {
                let x = CGFloat(k % 100) * cell
                let y = CGFloat(k / 100) * cell
                ink.fillRect(c, x, y, x + cell, y + cell, f)
                ink.line(c, x + cell * 0.2, y + cell * 0.3, x + cell * 0.45, y + cell * 0.2, hi, 2)
            }
        }
        for b in g.lavaBlobs {
            let hot = b.t >= b.warn
            let pulse = 0.5 + 0.5 * sin(CGFloat(now) / 160)
            for cc in b.cells {
                let x = CGFloat(cc.0) * cell
                let y = CGFloat(cc.1) * cell
                if hot {
                    ink.fillRect(c, x, y, x + cell, y + cell, Pal.c("#ef4444"))
                    ink.fillCircle(c, x + cell / 2, y + cell / 2, cell * (0.22 + 0.08 * pulse), Pal.c("#fde047"))
                    ink.strokeRect(c, x + 1, y + 1, x + cell - 1, y + cell - 1, cInk, 2)
                } else {
                    ink.fillRect(c, x, y, x + cell, y + cell, Pal.a(Pal.c("#fb923c"), 0.25 + 0.25 * pulse))
                    ink.strokeRect(c, x + 2, y + 2, x + cell - 2, y + cell - 2, Pal.a(Pal.c("#f97316"), 0.9), 2)
                }
            }
        }
        for s in g.stones {
            let x = CGFloat(s.x) * cell
            let y = CGFloat(s.y) * cell
            let path = ink.roundedPath(x + 2, y + 2, x + cell - 2, y + cell - 2, cell * 0.25)
            ink.fillPath(c, path, Pal.c("#9ca3af"))
            ink.strokePath(c, path, cInk, 2.5)
            ink.line(c, x + cell * 0.3, y + cell * 0.35, x + cell * 0.5, y + cell * 0.3, Pal.c("#e5e7eb"), 2, round: true)
        }
        for cr in g.crystals {
            let cx = (CGFloat(cr.x) + 0.5) * cell
            let cy = (CGFloat(cr.y) + 0.5) * cell
            let r = cell * 0.34
            let pu = 0.6 + 0.4 * sin(CGFloat(now) * 0.004 + CGFloat(cr.x * 2 + cr.y))
            ink.fillCircle(c, cx, cy, r * 1.9, Pal.a(Pal.c("#a78bfa"), 0.25 + 0.2 * pu))
            let path = CGMutablePath()
            path.move(to: CGPoint(x: cx, y: cy - r * 1.2))
            path.addLine(to: CGPoint(x: cx + r, y: cy))
            path.addLine(to: CGPoint(x: cx, y: cy + r * 1.1))
            path.addLine(to: CGPoint(x: cx - r, y: cy))
            path.closeSubpath()
            ink.fillPath(c, path, Pal.c("#c4b5fd"))
            ink.strokePath(c, path, cInk, max(1.5, cell * 0.05))
        }
    }

    // MARK: Karanlık Mağara

    /// Yılanın ve kristallerin çevresi dışında her yer karanlık.
    private func drawDarkness(_ c: Canvas, _ g: Game, _ interp: CGFloat, _ cell: CGFloat, _ boardSize: CGFloat) {
        let snake = g.snake
        if snake.isEmpty { return }
        let h = snake[0]
        let ph = g.prevSnake.first ?? h
        let hx = (lerpCoord(ph.x, h.x, interp) + 0.5) * cell
        let hy = (lerpCoord(ph.y, h.y, interp) + 0.5) * cell

        let space = CGColorSpaceCreateDeviceRGB()
        let colors = [UIColor(white: 0, alpha: 1).cgColor,
                      UIColor(white: 0, alpha: 247.0 / 255.0).cgColor,
                      UIColor(white: 0, alpha: 0).cgColor] as CFArray
        let grad = CGGradient(colorsSpace: space, colors: colors, locations: [0, 0.62, 1])!

        c.saveGState()
        c.beginTransparencyLayer(auxiliaryInfo: nil)
        ink.fillRect(c, 0, 0, boardSize, boardSize, Pal.a(Pal.c("#060414"), 0.97))
        c.setBlendMode(.destinationOut)
        func hole(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) {
            c.drawRadialGradient(grad, startCenter: CGPoint(x: x, y: y), startRadius: 0,
                                 endCenter: CGPoint(x: x, y: y), endRadius: r, options: [])
        }
        hole(hx, hy, g.caveR() * cell)
        for cr in g.crystals { hole((CGFloat(cr.x) + 0.5) * cell, (CGFloat(cr.y) + 0.5) * cell, 2.3 * cell) }
        c.setBlendMode(.normal)
        c.endTransparencyLayer()
        c.restoreGState()

        let gb = g.lvl("glowBug")
        if gb > 0 {
            let d = g.caveR()
            let t = CGFloat(Date().timeIntervalSince1970.truncatingRemainder(dividingBy: 100000)) * 1000
            for a in g.apples {
                let dist = hypot(CGFloat(a.x) + 0.5 - hx / cell, CGFloat(a.y) + 0.5 - hy / cell)
                if dist > d && dist <= d + 2 + CGFloat(gb) * 3 {
                    ink.fillCircle(c, (CGFloat(a.x) + 0.5) * cell, (CGFloat(a.y) + 0.5) * cell, cell * 0.16,
                                   Pal.a(Pal.c("#fda4af"), 0.45 + 0.35 * sin(t * 0.006 + CGFloat(a.x))))
                }
            }
        }
    }

    // MARK: elma

    private func drawApple(_ c: Canvas, _ a: Apple, _ cell: CGFloat, _ now: Int, _ magOn: Bool, _ magHx: CGFloat, _ magHy: CGFloat) {
        let tn = CGFloat(now)
        var ax = (CGFloat(a.x) + 0.5) * cell
        var ay = (CGFloat(a.y) + 0.5) * cell + sin(tn * 0.006 + a.bobOffset) * 2
        if magOn && a.pull > 0.01 {
            let k = a.pull * 0.5
            ax += (magHx - ax) * k + sin(tn * 0.05 + a.bobOffset) * a.pull * cell * 0.04
            ay += (magHy - ay) * k
        }
        let hitK = a.hitFlash
        let sizeBoost = 1 + min(0.3, CGFloat(a.maxHp - 1) * 0.035) + hitK * 0.14
        let r = cell * 0.36 * a.popScale * sizeBoost
        let special = a.isGolden || a.isGem

        // Gölge
        ink.fillOval(c, ax - r * 0.78, ay + r * 0.85 - r * 0.28, ax + r * 0.78, ay + r * 0.85 + r * 0.28, Pal.a(cInk, 0.22))

        // Parıltı yıldızları
        if special {
            c.saveGState()
            c.translateBy(x: ax, y: ay)
            c.rotate(by: tn * 0.003)
            let col = a.isGem ? Pal.c("#a5f3fc") : Pal.c("#fef08a")
            for _ in 0..<4 {
                c.rotate(by: .pi / 2)
                let p = CGMutablePath()
                p.move(to: CGPoint(x: 0, y: -r * 1.45))
                p.addLine(to: CGPoint(x: r * 0.22, y: -r * 0.95))
                p.addLine(to: CGPoint(x: -r * 0.22, y: -r * 0.95))
                p.closeSubpath()
                ink.fillPath(c, p, col)
            }
            c.restoreGState()
        }

        // Zehir halkası
        if a.poison > 0 { ink.strokeCircle(c, ax, ay, r * 1.22, Pal.c("#84cc16"), 3, dash: [4, 4]) }

        let lw = max(2.2, cell * 0.085)
        let body = a.isGem ? Pal.c("#22d3ee") : (a.isGolden ? Pal.c("#facc15") : Pal.c("#ef4444"))
        ink.fillCircle(c, ax, ay, r, body)
        ink.strokeCircle(c, ax, ay, r, cInk, lw)

        if hitK > 0 { ink.fillCircle(c, ax, ay, r, Pal.a(.white, hitK * 0.7)) }

        // Işık yansıması
        c.saveGState()
        c.translateBy(x: ax - r * 0.32, y: ay - r * 0.28)
        c.rotate(by: -0.6)
        ink.fillOval(c, -r * 0.24, -r * 0.14, r * 0.24, r * 0.14, .white)
        c.restoreGState()

        // Sap + yaprak
        let stem = CGMutablePath()
        stem.move(to: CGPoint(x: ax, y: ay - r * 0.85))
        stem.addQuadCurve(to: CGPoint(x: ax + r * 0.28, y: ay - r * 1.25), control: CGPoint(x: ax + r * 0.15, y: ay - r * 1.3))
        ink.strokePath(c, stem, cInk, lw)

        c.saveGState()
        c.translateBy(x: ax + r * 0.34, y: ay - r * 0.98)
        c.rotate(by: -0.45)
        ink.fillOval(c, -r * 0.32, -r * 0.17, r * 0.32, r * 0.17, Pal.c("#22c55e"))
        ink.strokeOval(c, -r * 0.32, -r * 0.17, r * 0.32, r * 0.17, cInk, lw)
        c.restoreGState()

        // Can
        if a.maxHp > 1 {
            let fs = max(10, floor(cell * 0.3))
            ink.text(c, fmt(a.hp), ax, ay + r * 0.12, fs, .white, align: .center, outline: cInk, lw: 4)

            let bw = cell * 0.78
            let bh = max(4, cell * 0.11)
            let bx = ax - bw / 2
            let by = ay - r * 1.5 - bh
            let ratio = max(0, min(1, CGFloat(a.hp) / CGFloat(a.maxHp)))
            ink.fillRect(c, bx, by, bx + bw, by + bh, cCream)
            ink.fillRect(c, bx, by, bx + bw * ratio, by + bh,
                         ratio > 0.5 ? Pal.c("#4ade80") : (ratio > 0.25 ? Pal.c("#facc15") : Pal.c("#ef4444")))
            ink.strokeRect(c, bx, by, bx + bw, by + bh, cInk, 2)
        }
    }

    // MARK: yılan

    private func drawSnake(_ c: Canvas, _ g: Game, _ interp: CGFloat, _ cell: CGFloat, _ now: Int) {
        let snake = g.snake
        if snake.isEmpty { return }
        let tn = CGFloat(now)
        let dir = g.dir
        let dx = CGFloat(dir.x), dy = CGFloat(dir.y)
        let isGhost = g.ghostSteps > 0
        let n = snake.count
        var ptsX = [CGFloat](repeating: 0, count: n)
        var ptsY = [CGFloat](repeating: 0, count: n)
        for i in 0..<n {
            let seg = snake[i]
            let pv = i < g.prevSnake.count ? g.prevSnake[i] : seg
            ptsX[i] = (lerpCoord(pv.x, seg.x, interp) + 0.5) * cell
            ptsY[i] = (lerpCoord(pv.y, seg.y, interp) + 0.5) * cell
        }
        let hx = ptsX[0]
        let hy = ptsY[0]

        // Elmaya yakınsa dil
        if g.mode == .playing && !g.apples.isEmpty {
            var minDist = Double.greatestFiniteMagnitude
            for a in g.apples {
                let d = hypot(Double(snake[0].x - a.x), Double(snake[0].y - a.y))
                if d < minDist { minDist = d }
            }
            if minDist < 3.6 || sin(Double(now) * 0.01) > 0.72 {
                let tongueLen = cell * (0.45 + sin(tn * 0.03) * 0.12)
                let tx = hx + dx * (cell * 0.38)
                let ty = hy + dy * (cell * 0.38)
                let tipX = tx + dx * tongueLen
                let tipY = ty + dy * tongueLen
                let perpX = -dy * cell * 0.14
                let perpY = dx * cell * 0.14
                let path = CGMutablePath()
                path.move(to: CGPoint(x: tx, y: ty)); path.addLine(to: CGPoint(x: tipX, y: tipY))
                path.move(to: CGPoint(x: tipX, y: tipY))
                path.addLine(to: CGPoint(x: tipX + dx * cell * 0.14 + perpX, y: tipY + dy * cell * 0.14 + perpY))
                path.move(to: CGPoint(x: tipX, y: tipY))
                path.addLine(to: CGPoint(x: tipX + dx * cell * 0.14 - perpX, y: tipY + dy * cell * 0.14 - perpY))
                ink.strokePath(c, path, Pal.c("#ef4444"), max(3, cell * 0.1), round: true)
            }
        }

        let lw = max(2.6, cell * 0.095)
        let drawBody = {
            for i in stride(from: n - 1, through: 0, by: -1) {
                let isHead = i == 0
                let taper: CGFloat = isHead ? 1.06 : max(0.62, 1 - (CGFloat(i) / CGFloat(n + 5)) * 0.36)
                var squash: CGFloat = 1
                if g.eatSquashTimer > 0 && i <= 2 {
                    squash = 1 + sin(g.eatSquashTimer * .pi) * (isHead ? 0.22 : 0.15)
                }
                let r = cell * 0.43 * taper * squash
                let x = ptsX[i]
                let y = ptsY[i]

                self.ink.fillOval(c, x - r * 0.85, y + r * 0.85 - r * 0.3, x + r * 0.85, y + r * 0.85 + r * 0.3, Pal.a(self.cInk, 0.18))

                let col = isHead ? Pal.c("#34d35c") : (i % 2 == 0 ? Pal.c("#2ec954") : Pal.c("#26b84a"))
                self.ink.fillCircle(c, x, y, r, col)
                self.ink.strokeCircle(c, x, y, r, self.cInk, lw)

                if !isHead && i % 2 == 1 { self.ink.fillCircle(c, x, y + r * 0.12, r * 0.38, Pal.c("#fde047")) }
            }
        }
        if isGhost { c.layerAlpha(140.0 / 255.0, drawBody) } else { drawBody() }

        // Gözler
        let eyeSpread = cell * 0.21
        let eyeForward = cell * 0.14
        let eyeR = cell * 0.21
        let e1x: CGFloat, e1y: CGFloat, e2x: CGFloat, e2y: CGFloat
        if dir.x != 0 {
            e1x = hx + dx * eyeForward; e2x = e1x
            e1y = hy - eyeSpread; e2y = hy + eyeSpread
        } else {
            e1y = hy + dy * eyeForward; e2y = e1y
            e1x = hx - eyeSpread; e2x = hx + eyeSpread
        }

        var lookX = dx
        var lookY = dy
        if !g.apples.isEmpty && g.mode == .playing {
            var nearest = g.apples[0]
            var minD = Double.greatestFiniteMagnitude
            for a in g.apples {
                let d = hypot(Double(a.x - snake[0].x), Double(a.y - snake[0].y))
                if d < minD { minD = d; nearest = a }
            }
            let ang = atan2(Double(nearest.y - snake[0].y), Double(nearest.x - snake[0].x))
            lookX = CGFloat(cos(ang))
            lookY = CGFloat(sin(ang))
        }

        let eyeLw = max(2, cell * 0.075)
        for k in 0..<2 {
            let ex = k == 0 ? e1x : e2x
            let ey = k == 0 ? e1y : e2y
            ink.fillCircle(c, ex, ey, eyeR, .white)
            ink.strokeCircle(c, ex, ey, eyeR, cInk, eyeLw)
            if g.mode == .bonked {
                c.saveGState()
                c.translateBy(x: ex, y: ey)
                c.rotate(by: tn * 0.018)
                let path = CGMutablePath()
                var a: CGFloat = 0
                var first = true
                let total = CGFloat.pi * 3.5
                while a < total {
                    let sr = (a / total) * (eyeR * 0.72)
                    let sx = cos(a) * sr
                    let sy = sin(a) * sr
                    if first { path.move(to: CGPoint(x: sx, y: sy)); first = false } else { path.addLine(to: CGPoint(x: sx, y: sy)) }
                    a += 0.35
                }
                ink.strokePath(c, path, cInk, 2)
                c.restoreGState()
            } else {
                let ppx = ex + lookX * eyeR * 0.34
                let ppy = ey + lookY * eyeR * 0.34
                ink.fillCircle(c, ppx, ppy, eyeR * 0.48, cInk)
                ink.fillCircle(c, ppx - eyeR * 0.14, ppy - eyeR * 0.14, eyeR * 0.18, .white)
            }
        }

        if g.mode == .bonked {
            for s in 0..<3 {
                let ang = tn * 0.01 + (CGFloat(s) * .pi * 2) / 3
                let sx = hx + cos(ang) * cell * 0.65
                let sy = hy - cell * 0.35 + sin(ang) * cell * 0.25
                drawMiniStar(c, sx, sy, cell * 0.19, Pal.c("#facc15"))
            }
        }
    }

    private func drawMiniStar(_ c: Canvas, _ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ color: UIColor) {
        let path = CGMutablePath()
        for i in 0..<10 {
            let rad = i % 2 == 0 ? r : r * 0.45
            let a = (CGFloat(i) * .pi) / 5 - .pi / 2
            let p = CGPoint(x: x + cos(a) * rad, y: y + sin(a) * rad)
            if i == 0 { path.move(to: p) } else { path.addLine(to: p) }
        }
        path.closeSubpath()
        ink.fillPath(c, path, color)
        ink.strokePath(c, path, cInk, 2)
    }

    private func drawBonk(_ c: Canvas, _ x: CGFloat, _ y: CGFloat, _ boardSize: CGFloat, _ word: String, _ now: Int) {
        let cx = max(70, min(boardSize - 70, x))
        let cy = max(55, min(boardSize - 55, y - 16))
        let scale = 1 + sin(CGFloat(now) * 0.03) * 0.08
        c.saveGState()
        c.translateBy(x: cx, y: cy)
        c.scaleBy(x: scale, y: scale)
        let spikes = 12
        let path = CGMutablePath()
        for i in 0..<(spikes * 2) {
            let r: CGFloat = i % 2 == 0 ? 54 : 34
            let a = (CGFloat(i) * .pi) / CGFloat(spikes)
            let p = CGPoint(x: cos(a) * r, y: sin(a) * r * 0.72)
            if i == 0 { path.move(to: p) } else { path.addLine(to: p) }
        }
        path.closeSubpath()
        ink.fillPath(c, path, Pal.c("#facc15"))
        ink.strokePath(c, path, cInk, 4)
        ink.text(c, word, 0, 2, 24, Pal.c("#ef4444"), align: .center, outline: cInk, lw: 6)
        c.restoreGState()
    }

    private func drawSwipeHint(_ c: Canvas, _ now: Int, _ bs: CGFloat) {
        let t = CGFloat(now % 2000) / 2000
        let e: CGFloat = t < 0.7 ? 0.5 - cos(t / 0.7 * .pi) / 2 : 1
        let y = bs * 0.8
        let x0 = bs * 0.3
        let x1 = bs * 0.7
        let r = bs * 0.05
        let al: CGFloat = t < 0.7 ? 1 : 1 - (t - 0.7) / 0.3
        let xe = x0 + (x1 - x0) * e
        c.layerAlpha(max(0, min(1, al))) {
            ink.line(c, x0, y, xe, y, Pal.a(Pal.c("#fff8e7"), 0.85), r * 0.5, round: true, dash: [r * 0.6, r * 1.1])
            ink.fillCircle(c, xe, y, r, cCream)
            ink.strokeCircle(c, xe, y, r, cInk, 4)
            ink.fillCircle(c, xe, y, r * 0.45, Pal.c("#facc15"))
        }
    }
}
