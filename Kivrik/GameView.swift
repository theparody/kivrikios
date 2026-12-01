import UIKit

/// Ekranın altında küçük görünür; hangi sürümün çalıştığını anlamak için.
let BUILD_TAG = "iOS sürüm 1 • native"

final class R {
    var l: CGFloat = 0, t: CGFloat = 0, r: CGFloat = 0, b: CGFloat = 0
    @discardableResult
    func set(_ l: CGFloat, _ t: CGFloat, _ r: CGFloat, _ b: CGFloat) -> R {
        self.l = l; self.t = t; self.r = r; self.b = b
        return self
    }
    var w: CGFloat { r - l }
    var h: CGFloat { b - t }
    var cx: CGFloat { (l + r) / 2 }
    var cy: CGFloat { (t + b) / 2 }
    func has(_ x: CGFloat, _ y: CGFloat) -> Bool { x >= l && x <= r && y >= t && y <= b }
}

/// Sinematik parçaları için tohumlu rastgele sayı üreteci.
struct SplitMix64: RandomNumberGenerator {
    var state: UInt64
    init(seed: UInt64) { state = seed }
    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
}

/// Tüm arayüzü (HUD, tahta, yön tuşları, yetenek ağacı, onay pencereleri) tek bir özel UIView içinde
/// Core Graphics ile çizen native ekran. Koordinatlar nokta (pt) cinsindendir.
final class GameView: UIView, GameHost {

    // MARK: durum
    private var st: GameState
    private var game: Game!
    private let ink = Ink()
    private lazy var board = Board(ink: ink)

    private var W: CGFloat = 360
    private var H: CGFloat = 640
    private var ox: CGFloat = 0
    private var oy: CGFloat = 0

    // ---- yerleşim ----
    private var btn: [String: R] = [:]
    private var btnOrder: [String] = []
    private let stage = R()
    private let canvasRect = R()
    private let logo = R()
    private var statRowY: CGFloat = 60
    private var titleX: CGFloat = 0
    private let vp = R()
    private let panel = R()
    private let tipRect = R()

    // ---- basılı/animasyon durumu ----
    private var pressedPtr: [Int: String] = [:]
    private var pressedUntil: [String: Int] = [:]
    private var shakeUntil: [String: Int] = [:]
    private var nodeAnim: [String: (Character, Int)] = [:]

    // ---- bildirim ----
    private var toastText = ""
    private var toastStart = 0

    // ---- pencereler ----
    private var confirmOpen = false
    private var replantOpen = false
    private var shopOpen = false
    private var shopScroll: CGFloat = 0
    private var shopMax: CGFloat = 0
    private var shopDownY: CGFloat = 0
    private var shopDragging = false
    private var shopTotalH: CGFloat = 0
    private let shopVp = R()
    private var row2Show = false
    private var row2Checked = false
    private var replantPulse = false
    private func anyModal() -> Bool { confirmOpen || replantOpen || shopOpen || menuOpen }

    // ---- menü ----
    private var menuOpen = false
    private var menuPaused = false
    private let menuRect = R()
    private struct MLabel { let text: String; let x: CGFloat; let y: CGFloat; let size: CGFloat }
    private var menuLabels: [MLabel] = []
    private func dsc() -> CGFloat { [1, 1.2, 1.34][min(max(st.btnSize, 0), 2)] }
    private func swipeThreshold() -> CGFloat { [36, 24, 14][min(max(st.swipeSens, 0), 2)] }

    private let modalRect = R()
    private let shopRect = R()

    // ---- sinematik: 1 = Evrenin yapısı bozuluyor, 2 = Oyun bitti ----
    private var cineKind = 0
    private var cineStart = 0
    private struct Frag { let x, y, w, h: CGFloat; let color: UIColor; let dx, dy, rot, delay, dur: CGFloat }
    private var frags: [Frag] = []

    // ---- yetenek ağacı ----
    private var panX: CGFloat = 0
    private var panY: CGFloat = 0
    private var zoom: CGFloat = 1
    private var selected = "down"
    private var treeSummary = ""
    private var hintVisible = true
    private var needCenter = false
    private let ZMIN: CGFloat = 0.4
    private let ZMAX: CGFloat = 1.8

    private var swipeX: CGFloat = 0
    private var swipeY: CGFloat = 0
    private var swipePtr = -1

    private var panning = false
    private var panPtr = -1
    private var panLastX: CGFloat = 0
    private var panLastY: CGFloat = 0
    private var panTotal: CGFloat = 0
    private var downNode: String?
    private var longFired = false
    private var pinchDist: CGFloat = 0
    private var pinching = false
    private var longWork: DispatchWorkItem?
    private let slop: CGFloat = 8

    // ---- kayıt (en fazla 2,5 sn'de bir diske yazılır) ----
    private var saveDirty = false
    private var lastSave = 0

    // ---- döngü ----
    private var link: CADisplayLink?
    private var lastTimestamp: CFTimeInterval = 0
    private var running = false

    // ---- dokunma kimlikleri ----
    private var touchIds: [ObjectIdentifier: Int] = [:]
    private var activeTouches: [UITouch] = []
    private var nextPid = 0

    // ---- yerleşim ara değerleri ----
    private let m: CGFloat = 12
    private var padTop: CGFloat = 0
    private var speedBarR = R()
    private var treeBtnR = R()
    private var hdrB: CGFloat = 0
    private var cardT: CGFloat = 0
    private var cardB: CGFloat = 0
    private var descLayout: Ink.TextBlock?
    private var sumLayout: Ink.TextBlock?

    private enum Act { case down, pointerDown, move, up, pointerUp, cancel }

    // MARK: başlatma

    override init(frame: CGRect) {
        st = Store.load()
        super.init(frame: frame)
        commonInit()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) yok") }

    private func commonInit() {
        isMultipleTouchEnabled = true
        isOpaque = true
        contentMode = .redraw
        backgroundColor = Pal.c("#87e0ff")
        game = Game(st, host: self)
        Sfx.shared.start()
        Sfx.shared.enabled = st.soundEnabled
        Haptics.prepare()
        game.startRun()
        if st.chaosIntro { startCine(1) } else if st.shopPending { shopOpen = true }

        let nc = NotificationCenter.default
        nc.addObserver(self, selector: #selector(hostResume), name: UIApplication.didBecomeActiveNotification, object: nil)
        nc.addObserver(self, selector: #selector(hostPause), name: UIApplication.willResignActiveNotification, object: nil)
        nc.addObserver(self, selector: #selector(hostPause), name: UIApplication.didEnterBackgroundNotification, object: nil)
    }

    deinit {
        link?.invalidate()
        NotificationCenter.default.removeObserver(self)
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window != nil { hostResume() } else { stopLoop() }
    }

    @objc func hostResume() {
        if window == nil || running { return }
        running = true
        lastTimestamp = 0
        Sfx.shared.resume()
        let l = CADisplayLink(target: self, selector: #selector(frame(_:)))
        l.add(to: .main, forMode: .common)
        link = l
    }

    @objc func hostPause() {
        game.autoPause()
        Store.save(st)
        stopLoop()
    }

    private func stopLoop() {
        running = false
        link?.invalidate()
        link = nil
    }

    @objc private func frame(_ l: CADisplayLink) {
        let now = nowMs()
        let dt = lastTimestamp == 0 ? 0 : min(0.1, l.timestamp - lastTimestamp)
        lastTimestamp = l.timestamp
        game.update(CGFloat(dt), now)
        if saveDirty && now - lastSave > 2500 { flushSave() }
        setNeedsDisplay()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let ins = safeAreaInsets
        ox = ins.left
        oy = ins.top
        W = bounds.width - ins.left - ins.right
        H = bounds.height - ins.top - ins.bottom
        needCenter = true
    }

    // MARK: GameHost

    func save() {
        saveDirty = true
        if nowMs() - lastSave > 2500 { flushSave() }
    }

    private func flushSave() {
        Store.save(st)
        saveDirty = false
        lastSave = nowMs()
    }

    func toast(_ msg: String) {
        toastText = msg
        toastStart = nowMs()
    }

    func openTree(fromDeath: Bool) {
        game.mode = .tree
        hintVisible = true
        if fromDeath {
            if game.runApples > 0 {
                treeSummary = "KÜT! Bu turda +\(game.runApples) elma topladın!" +
                    (game.newRecord ? " YENİ REKOR!" : " (Rekor: \(game.bestHere()))") + " Yeni dallar aç!"
            } else {
                treeSummary = "Çite çarptın! Ağaçtaki yeteneklere göz at ve tekrar dene!"
            }
        } else {
            treeSummary = "Elmalarını harca, yeni dallar aç ve bahçeye hükmet!"
        }
        if let fb = Tree.ALL.first(where: { game.isVisible($0) && game.lvl($0.id) < $0.maxLevel && st.apples >= game.cost($0) }) {
            selected = fb.id
        } else {
            if let cur = Tree.MAP[selected], game.isVisible(cur) {} else { selected = "down" }
        }
        needCenter = true
    }

    func closeTree() {}

    // MARK: yardımcılar

    private func nowMs() -> Int { Int(CACurrentMediaTime() * 1000) }

    private func haptic(_ ms: Int) {
        if !st.hapticsEnabled { return }
        Haptics.tap(ms)
    }

    private func hapticNope() {
        if !st.hapticsEnabled { return }
        Haptics.nope()
    }

    private func layoutOf(_ text: String, _ size: CGFloat, _ width: CGFloat, _ color: UIColor, _ maxLines: Int, center: Bool = false) -> Ink.TextBlock {
        ink.layout(text, size: size, width: width, color: color, maxLines: maxLines, center: center)
    }

    @discardableResult
    private func setBtn(_ id: String, _ l: CGFloat, _ t: CGFloat, _ r: CGFloat, _ b: CGFloat) -> R {
        if let rect = btn[id] { return rect.set(l, t, r, b) }
        let rect = R()
        btn[id] = rect
        btnOrder.append(id)
        return rect.set(l, t, r, b)
    }

    private func clearBtns() { btn.removeAll(); btnOrder.removeAll() }

    private func isPressed(_ id: String) -> Bool {
        pressedPtr.values.contains(id) || (pressedUntil[id] ?? 0) > nowMs()
    }

    private func fullDim(_ c: Canvas, _ alpha: CGFloat) {
        ink.fillRect(c, -ox, -oy, bounds.width - ox, bounds.height - oy, Pal.a(Pal.INK, alpha))
    }

    // MARK: menü / sinematik

    private func openMenu() {
        menuPaused = game.mode == .playing
        if menuPaused { game.togglePause(nowMs()) }
        menuOpen = true
        Sfx.shared.pop()
    }

    private func closeMenu() {
        menuOpen = false
        if menuPaused && game.mode == .paused { game.inputLockUntil = nowMs() + 500 }
        menuPaused = false
        Store.save(st)
    }

    private func startCine(_ kind: Int) {
        cineKind = kind
        cineStart = nowMs()
        let cols: [UIColor] = kind == 1
            ? ["#ef4444", "#22d3ee", "#facc15", "#a78bfa", "#4ade80", "#f8fafc"].map(Pal.c)
            : ["#4ade80", "#facc15", "#22d3ee", "#f472b6", "#fde68a"].map(Pal.c)
        var rnd = SplitMix64(seed: UInt64(kind * 7919))
        func r() -> CGFloat { CGFloat.random(in: 0..<1, using: &rnd) }
        let count = kind == 1 ? 46 : 40
        frags = (0..<count).map { i in
            let s = 14 + r() * 46
            return Frag(x: r(), y: r(), w: s, h: s * (0.5 + r()), color: cols[i % cols.count],
                        dx: (r() - 0.5) * 300, dy: (r() - 0.5) * 300, rot: (r() - 0.5) * 540,
                        delay: r() * 3.2, dur: 1.4 + r() * 1.6)
        }
        if kind == 1 { Sfx.shared.boom() } else { st.finished = true; Store.save(st); Sfx.shared.pop() }
    }

    private func cineSec() -> CGFloat { CGFloat(nowMs() - cineStart) / 1000 }
    private func cineReady() -> Bool { cineSec() > (cineKind == 1 ? 4.8 : 2.4) }

    private func closeCine() {
        let k = cineKind
        cineKind = 0
        if k == 1 {
            st.chaosIntro = false
            Store.save(st)
            if st.shopPending { shopScroll = 0; shopOpen = true }
        }
    }

    private func fade(_ t: CGFloat, _ from: CGFloat, _ dur: CGFloat) -> CGFloat { max(0, min(1, (t - from) / dur)) }

    private func drawCine(_ c: Canvas, _ now: Int) {
        let t = cineSec()
        c.saveGState()
        if cineKind == 1 && t > 1.7 && t < 4.3 {
            c.translateBy(x: (CGFloat.random(in: 0..<1) - 0.5) * 12, y: (CGFloat.random(in: 0..<1) - 0.5) * 10)
        }
        let bg = Pal.c("#05030d")
        if cineKind == 1 {
            ink.fillRect(c, -ox - 20, -oy - 20, bounds.width + 20, bounds.height + 20, bg)
        } else {
            ink.fillRect(c, -ox, -oy, bounds.width, bounds.height, bg)
            let rad = max(W, H) * 0.7
            let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                  colors: [Pal.c("#0f3d2e").cgColor, bg.cgColor] as CFArray, locations: [0, 1])!
            c.drawRadialGradient(grad, startCenter: CGPoint(x: W / 2, y: H * 0.4), startRadius: 0,
                                 endCenter: CGPoint(x: W / 2, y: H * 0.4), endRadius: rad, options: [])
        }
        // parçalar
        for f in frags {
            let tt = t - f.delay
            if tt < 0 { continue }
            let p = tt.truncatingRemainder(dividingBy: f.dur) / f.dur
            let al: CGFloat = p < 0.15 ? p / 0.15 * 0.95 : 0.95 * (1 - (p - 0.15) / 0.85)
            let sc = 0.4 + 1.2 * p
            c.saveGState()
            c.translateBy(x: f.x * W + f.dx * p, y: f.y * H + f.dy * p)
            c.rotateDeg(f.rot * p)
            c.scaleBy(x: sc, y: sc)
            ink.fillRect(c, -f.w / 2, -f.h / 2, f.w / 2, f.h / 2, Pal.a(f.color, al * 0.8))
            ink.strokeRect(c, -f.w / 2, -f.h / 2, f.w / 2, f.h / 2, Pal.a(Pal.INK, al), 2)
            c.restoreGState()
        }
        if cineKind == 1 {
            let a = fade(t, 0.7, 0.6)
            let glitch = t > 1.7
            let gx: CGFloat = (glitch && (Int(t * 10) % 3 == 0)) ? (CGFloat.random(in: 0..<1) - 0.5) * 16 : 0
            for (i, line) in ["EVRENİN YAPISI", "BOZULUYOR…"].enumerated() {
                let y = H * 0.38 + CGFloat(i) * 46
                ink.text(c, line, W / 2 + gx - 3, y, 34, Pal.a(Pal.c("#22d3ee"), a))
                ink.text(c, line, W / 2 + gx + 3, y, 34, Pal.a(Pal.c("#ff2d6f"), a))
                ink.text(c, line, W / 2 + gx, y, 34, Pal.a(.white, a))
            }
            let sa = fade(t, 3.0, 0.8)
            if sa > 0 {
                let sl = layoutOf("Haritalar artık birbirine karışıyor. Buz lavla, karanlık taşla yer değiştirdi… Kutsal Ağaç'ın tüm gücünü topla!",
                                  14, min(W - 48, 340), Pal.a(Pal.c("#fde68a"), sa), 6, center: true)
                c.saveGState(); c.translateBy(x: (W - sl.width) / 2, y: H * 0.38 + 100); sl.draw(at: .zero); c.restoreGState()
            }
            let ta = fade(t, 4.8, 0.6)
            if ta > 0 { ink.text(c, "devam etmek için dokun", W / 2, H * 0.38 + 230, 13, Pal.a(.white, ta)) }
        } else {
            c.saveGState(); c.translateBy(x: W / 2, y: H * 0.22); c.rotateDeg(t * 25); c.translateBy(x: -W / 2, y: -H * 0.22)
            ink.text(c, "🌍", W / 2, H * 0.22, 96, .white)
            c.restoreGState()
            ink.text(c, "OYUN BİTTİ!", W / 2, H * 0.38, 38, .white, align: .center, outline: Pal.INK, lw: 8)
            let sa = fade(t, 0.6, 1)
            let sl = layoutOf("Kıvrık Yılan tüm haritaları, tüm yetenekleri ve Kutsal Ağaç'ı bitirdi. Evrenin yapısı yeniden onarıldı. Oynadığın için çok teşekkürler!",
                              14, min(W - 48, 340), Pal.a(Pal.c("#fde68a"), sa), 6, center: true)
            c.saveGState(); c.translateBy(x: (W - sl.width) / 2, y: H * 0.38 + 34); sl.draw(at: .zero); c.restoreGState()
            let ca = fade(t, 1.6, 1)
            if ca > 0 {
                let chips = ["🍎 \(fmt(st.totalApplesCollected)) elma", "🌱 \(st.seedsEarned) tohum", "🔁 \(st.prestiges) ekim", "🎮 \(st.runs) tur"]
                var cy = H * 0.38 + 34 + sl.height + 18
                for row in 0..<2 {
                    let a = chips[row * 2], b = chips[row * 2 + 1]
                    let wa = ink.richWidth(a, 13) + 22, wb = ink.richWidth(b, 13) + 22
                    var x = (W - (wa + wb + 8)) / 2
                    for (txt, w) in [(a, wa), (b, wb)] {
                        c.layerAlpha(ca) {
                            ink.comicBox(c, x, cy, x + w, cy + 28, 14, Pal.CREAM, 3, 3)
                            ink.rich(c, txt, x + w / 2, cy + 14, 13, Pal.INK, 0)
                        }
                        x += w + 8
                    }
                    cy += 36
                }
                let ba = fade(t, 2.4, 0.8)
                if ba > 0 {
                    let bw: CGFloat = 210
                    let bx = (W - bw) / 2
                    c.layerAlpha(ba) {
                        ink.comicBox(c, bx, cy + 14, bx + bw, cy + 54, 16, Pal.c("#86efac"), 3.5, 5)
                        ink.text(c, "Oynamaya devam et", W / 2, cy + 34, 15, Pal.INK)
                    }
                }
            }
        }
        c.restoreGState()
    }

    // MARK: yerleşim hesabı

    private func relayout() {
        clearBtns()
        let gm = game!

        // ---- üst bar ----
        logo.set(m, 8, m + 40, 48)
        titleX = m + 40 + 10
        setBtn("menu", W - m - 40, 8, W - m, 48)
        statRowY = 60

        // ---- tahta ----
        let stageTop: CGFloat = 110
        if !row2Checked || gm.mode == .ready {
            row2Checked = true
            let av = Prestige.available(st)
            row2Show = av || st.prestiges > 0 || st.seeds > 0 || Prestige.finaleReady(st)
            if av && !st.prestigeSeen && gm.mode == .ready {
                st.prestigeSeen = true
                replantPulse = true
                toast("🌱 Yeniden Ek açıldı! Altın Tohum kazan, Kutsal Ağaç'ta kalıcı güç al!")
                save()
            }
        }
        let row2H: CGFloat = row2Show ? 46 : 0
        let reserve: CGFloat = 10 + 12 + 45 + 16 + 109 + 18 + row2H
        var s = min(min(W - 2 * m, 540), H - stageTop - reserve)
        s = max(s, 200)
        s = min(s, W - 2 * m)
        stage.set((W - s) / 2, stageTop, (W + s) / 2, stageTop + s)
        canvasRect.set(stage.l + 13, stage.t + 13, stage.r - 13, stage.b - 13)

        // ---- alt panel ----
        let pY = stage.b + 10 + 12
        padTop = pY
        let ac = gm.affordableCount()
        let showTree = ac > 0 || st.totalApplesCollected > 0
        let showSpeed = gm.lvl("speedGear") > 0
        let treeW: CGFloat = showTree ? ink.richWidth("🌳 Yetenek Ağacı", 14) + 28 + (ac > 0 ? 28 : 0) : 0
        let speedW: CGFloat = showSpeed ? 3 * 38 + 2 * 4 + 14 : 0
        let total = treeW + speedW + ((showTree && showSpeed) ? 10 : 0)
        var px = (W - total) / 2
        if showTree { treeBtnR = setBtn("tree", px, pY, px + treeW, pY + 40); px += treeW + 10 }
        if showSpeed {
            speedBarR = R().set(px, pY + 2, px + speedW, pY + 38)
            var sx = px + 7
            for id in ["speedSlow", "speedNormal", "speedTurbo"] {
                setBtn(id, sx, pY + 5, sx + 38, pY + 35)
                sx += 42
            }
            if gm.speedTipOn {
                tipRect.set(speedBarR.r - 240, speedBarR.t - 14 - 86, speedBarR.r, speedBarR.t - 14)
                if tipRect.l < 8 { tipRect.set(8, tipRect.t, 248, tipRect.b) }
                btn["tip"] = tipRect
                btnOrder.append("tip")
            }
        }

        // ---- yön tuşları ----
        if row2Show {
            let w2 = min(W - 2 * m, 360)
            let l2 = (W - w2) / 2
            let bw2 = (w2 - 10) / 2
            setBtn("replant", l2, pY + 46, l2 + bw2, pY + 46 + 40)
            setBtn("shop", l2 + bw2 + 10, pY + 46, l2 + 2 * bw2 + 10, pY + 46 + 40)
        }
        let dy0 = pY + 40 + 5 + 16 + row2H
        let ds = min(dsc(), max(1, (H - dy0 - 34) / 104))
        let gap = 8 * ds
        let tw = 192 * ds
        let kw = (tw - 2 * gap) / 3
        let kh = 48 * ds
        let kl = (W - tw) / 2
        setBtn("padUp", kl + kw + gap, dy0, kl + 2 * kw + gap, dy0 + kh)
        setBtn("padLeft", kl, dy0 + kh + gap, kl + kw, dy0 + 2 * kh + gap)
        setBtn("padDown", kl + kw + gap, dy0 + kh + gap, kl + 2 * kw + gap, dy0 + 2 * kh + gap)
        setBtn("padRight", kl + 2 * kw + 2 * gap, dy0 + kh + gap, kl + 3 * kw + 2 * gap, dy0 + 2 * kh + gap)

        // ---- yetenek ağacı ----
        if gm.mode == .tree { layoutTree() }

        // ---- Yeniden Ek onayı ----
        if replantOpen {
            clearBtns()
            let dw = min(W - 32, 384)
            let dl = (W - dw) / 2
            let body = layoutOf(replantText(), 14, dw - 40, Pal.c("#231f20"), 9)
            let dh = 20 + 30 + 8 + body.height + 20 + 44 + 20
            let dt = (H - dh) / 2
            modalRect.set(dl, dt, dl + dw, dt + dh)
            let by = modalRect.b - 20 - 40
            let cw = (dw - 40 - 10) / 2
            setBtn("mCancel", dl + 20, by, dl + 20 + cw, by + 40)
            setBtn("mConfirm", dl + 20 + cw + 10, by, dl + 20 + 2 * cw + 10, by + 40)
        }
        // ---- Kutsal Ağaç ----
        if shopOpen {
            clearBtns()
            shopRect.set(10, 10, W - 10, H - 10)
            setBtn("shopDone", shopRect.l + 16, shopRect.b - 16 - 44, shopRect.r - 16, shopRect.b - 16)
            shopVp.set(shopRect.l + 12, shopRect.t + 62, shopRect.r - 12, shopRect.b - 16 - 44 - 12)
            let rowH: CGFloat = 86
            shopTotalH = CGFloat(Prestige.ALL.count) * rowH
            shopMax = max(0, shopTotalH - shopVp.h)
            shopScroll = min(max(shopScroll, 0), shopMax)
            for (i, u) in Prestige.ALL.enumerated() {
                let top = shopVp.t + CGFloat(i) * rowH - shopScroll
                let bl = shopVp.r - 8 - 92
                let bt = top + 22
                if bt >= shopVp.t - 4 && bt + 38 <= shopVp.b + 4 { setBtn("pb:" + u.id, bl, bt, bl + 92, bt + 38) }
            }
        }
        // ---- menü ----
        if menuOpen {
            clearBtns()
            menuLabels.removeAll()
            let mw = min(W - 32, 380)
            let ml = (W - mw) / 2
            let mh: CGFloat = 24 + 34 + 8 + 2 * 52 + 2 * (22 + 40 + 12) + 46 + 10 + 48 + 24
            let mt = max(10, (H - mh) / 2)
            menuRect.set(ml, mt, ml + mw, mt + mh)
            var y = mt + 24 + 34 + 8
            let tw2: CGFloat = 104
            menuLabels.append(MLabel(text: "🔊 Ses", x: ml + 22, y: y + 20, size: 15))
            setBtn("mSound", ml + mw - 22 - tw2, y, ml + mw - 22, y + 40)
            y += 52
            menuLabels.append(MLabel(text: "📳 Titreşim", x: ml + 22, y: y + 20, size: 15))
            setBtn("mHaptic", ml + mw - 22 - tw2, y, ml + mw - 22, y + 40)
            y += 52
            let sw = (mw - 44 - 16) / 3
            menuLabels.append(MLabel(text: "🎮 Buton boyutu", x: ml + 22, y: y + 10, size: 14))
            y += 22
            for i in 0..<3 {
                let l = ml + 22 + CGFloat(i) * (sw + 8)
                setBtn("mSize\(i)", l, y, l + sw, y + 40)
            }
            y += 52
            menuLabels.append(MLabel(text: "👆 Kaydırma hızı", x: ml + 22, y: y + 10, size: 14))
            y += 22
            for i in 0..<3 {
                let l = ml + 22 + CGFloat(i) * (sw + 8)
                setBtn("mSw\(i)", l, y, l + sw, y + 40)
            }
            y += 52
            setBtn("mReset", ml + 22, y, ml + mw - 22, y + 40)
            y += 50
            setBtn("mResume", ml + 22, y, ml + mw - 22, y + 44)
        }
        // ---- onay penceresi ----
        if confirmOpen {
            clearBtns()
            let dw = min(W - 32, 384)
            let dl = (W - dw) / 2
            let body = layoutOf("Tüm elmaların ve açtığın yetenek ağacı sıfırlanacak, en baştan sadece sağa giderek başlayacaksın. Emin misin?",
                                14, dw - 40, Pal.c("#231f20"), 6)
            let dh = 20 + 30 + 8 + body.height + 20 + 44 + 20
            let dt = (H - dh) / 2
            modalRect.set(dl, dt, dl + dw, dt + dh)
            let by = modalRect.b - 20 - 40
            let cw = (dw - 40 - 10) / 2
            setBtn("mCancel", dl + 20, by, dl + 20 + cw, by + 40)
            setBtn("mConfirm", dl + 20 + cw + 10, by, dl + 20 + 2 * cw + 10, by + 40)
        }
    }

    private func replantText() -> String {
        let gain = Prestige.seedGain(st)
        let next: String
        switch st.gardenTier {
        case 0: next = "Taş Bahçe açılacak!"
        case 1: next = "Buz Gölü açılacak!"
        case 2: next = "Volkan açılacak!"
        case 3: next = "Karanlık Mağara açılacak!"
        default: next = "Bahçen aynı kalır."
        }
        return "+\(gain) Altın Tohum kazanacaksın. Elmaların ve yetenek ağacın sıfırlanır; Kutsal Ağaç yükseltmelerin kalır. \(next) Emin misin?"
    }

    private func closeShop() {
        shopOpen = false
        st.shopPending = false
        save()
    }

    private func layoutTree() {
        clearBtns() // ağaç açıkken alttaki ana ekran tuşlarına dokunulamaz
        panel.set(10, 10, W - 10, H - 10)
        let inL = panel.l + 4
        let inR = panel.r - 4

        let sum = layoutOf(treeSummary, 11, inR - inL - 24, Pal.a(Pal.INK, 0.8), 3)
        sumLayout = sum
        hdrB = panel.t + 4 + 8 + 36 + 4 + sum.height + 8

        let cl = inL + 12
        let cr = inR - 12
        let playB = panel.b - 4 - 14
        setBtn("play", cl, playB - 56, cr, playB)
        cardB = playB - 56 - 16

        let sk = Tree.MAP[selected] ?? Tree.ALL[0]
        let desc = layoutOf(sk.desc, 12, (cr - cl) - 32, Pal.a(Pal.INK, 0.85), 7)
        descLayout = desc
        let cardH = 16 + 48 + 8 + desc.height + 8 + 9 + 34 + 16
        cardT = cardB - cardH

        vp.set(cl, hdrB + 12, cr, cardT - 14)
        if vp.h < 120 { vp.b = vp.t + 120 }

        setBtn("center", inR - 12 - 40, panel.t + 4 + 8, inR - 12, panel.t + 4 + 8 + 32)
        setBtn("zoomIn", vp.r - 10 - 36, vp.t + 10, vp.r - 10, vp.t + 46)
        setBtn("zoomOut", vp.r - 10 - 36, vp.t + 52, vp.r - 10, vp.t + 88)

        let buyW: CGFloat = 118
        setBtn("buy", cr - 16 - buyW, cardB - 16 - 34, cr - 16, cardB - 16)

        if needCenter {
            needCenter = false
            centerTree()
        }
    }

    private func centerTree() {
        let sk = Tree.MAP[selected] ?? Tree.MAP["right"]!
        zoom = vp.w < 520 ? 0.8 : 1
        panX = vp.w / 2 - sk.x * zoom
        panY = vp.h * 0.55 - sk.y * zoom
    }

    // MARK: ÇİZİM

    override func draw(_ rect: CGRect) {
        guard let c = UIGraphicsGetCurrentContext() else { return }
        let t = nowMs()
        drawBackdrop(c)
        c.saveGState()
        c.translateBy(x: ox, y: oy)
        relayout()

        drawHeader(c)
        drawStatRow(c)
        drawStage(c, t)
        drawControls(c, t)
        drawDpad(c, t)
        ink.text(c, BUILD_TAG, W / 2, H - 8, 10, Pal.a(Pal.INK, 0.45))

        if game.mode == .tree { drawTreeOverlay(c, t) }
        if menuOpen { drawMenu(c) }
        if replantOpen { drawReplantModal(c) }
        if shopOpen { drawShop(c) }
        if confirmOpen { drawModal(c) }
        drawToast(c, t)
        if cineKind != 0 { drawCine(c, t) }
        c.restoreGState()
    }

    private func drawBackdrop(_ c: Canvas) {
        let bw = bounds.width, bh = bounds.height
        let space = CGColorSpaceCreateDeviceRGB()
        let sky = CGGradient(colorsSpace: space,
                             colors: [Pal.c("#87e0ff").cgColor, Pal.c("#c8f4ff").cgColor, Pal.c("#b2eb88").cgColor] as CFArray,
                             locations: [0, 0.55, 1])!
        c.drawLinearGradient(sky, start: .zero, end: CGPoint(x: 0, y: bh), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        func blob(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat, _ a: CGFloat) {
            let g = CGGradient(colorsSpace: space,
                               colors: [UIColor(white: 1, alpha: a).cgColor, UIColor(white: 1, alpha: 0).cgColor] as CFArray,
                               locations: [0, 1])!
            c.drawRadialGradient(g, startCenter: CGPoint(x: cx, y: cy), startRadius: 0,
                                 endCenter: CGPoint(x: cx, y: cy), endRadius: r, options: [])
        }
        blob(bw * 0.12, bh * 0.18, bw * 0.3, 0.7)
        blob(bw * 0.88, bh * 0.14, bw * 0.32, 0.65)
    }

    private func iconBtn(_ c: Canvas, _ id: String, _ fill: UIColor, _ key: String, _ enabled: Bool = true) {
        guard let r = btn[id] else { return }
        let pr = isPressed(id) && enabled
        ink.comicBox(c, r.l, r.t, r.r, r.b, 16, fill, 3.5, 5, pressed: pr, alpha: enabled ? 1 : 0.55)
        let dy: CGFloat = pr ? 4 : 0
        Glyphs.drawEmoji(c, key, r.cx - 12, r.cy - 12 + dy, 24)
    }

    private lazy var logoTail: CGPath = SvgPath.parse("M20 29v6M20 35l-3 3M20 35l3 3")
    private lazy var logoSmile: CGPath = SvgPath.parse("M13 27q7 4.5 14 0")

    private func drawHeader(_ c: Canvas) {
        // logo
        ink.comicBox(c, logo.l, logo.t, logo.r, logo.b, 16, Pal.c("#4ade80"), 3.5, 4)
        c.saveGState()
        let side: CGFloat = 40 - 7 - 2
        c.translateBy(x: logo.l + 3.5 + 1, y: logo.t + 3.5 + 1)
        c.scaleBy(x: side / 40, y: side / 40)
        ink.strokePath(c, logoTail, Pal.c("#ef4444"), 2.4, round: true)
        ink.fillCircle(c, 13, 17, 6.6, .white)
        ink.strokeCircle(c, 13, 17, 6.6, Pal.INK, 2.6)
        ink.fillCircle(c, 27, 17, 6.6, .white)
        ink.strokeCircle(c, 27, 17, 6.6, Pal.INK, 2.6)
        ink.fillCircle(c, 14.4, 18.4, 2.8, Pal.INK)
        ink.fillCircle(c, 25.6, 18.4, 2.8, Pal.INK)
        ink.fillCircle(c, 15.2, 17.4, 0.9, .white)
        ink.fillCircle(c, 26.4, 17.4, 0.9, .white)
        ink.strokePath(c, logoSmile, Pal.INK, 2.4, round: true)
        c.restoreGState()

        // başlık
        ink.text(c, "KIVRIK", titleX + 2, 8 + 15 + 2, 24, Pal.CREAM, align: .left)
        ink.text(c, "KIVRIK", titleX, 8 + 15, 24, Pal.INK, align: .left)

        // turbo etiketi
        let gear = game.lvl("speedGear")
        if gear > 0 && st.speedMode == "turbo" {
            let label = "🐇 TURBO +%\([0, 10, 20, 50][gear])"
            let w = ink.richWidth(label, 10) + 14
            ink.bordered(c, titleX, 8 + 27, titleX + w, 8 + 27 + 16, 8, Pal.c("#fde047"), 2)
            ink.rich(c, label, titleX + w / 2, 8 + 35, 10, Pal.INK, 0)
        }

        iconBtn(c, "menu", Pal.c("#fde68a"), "⏸", game.mode != .tree)
    }

    private func statPill(_ c: Canvas, _ x: CGFloat, _ y: CGFloat, _ icon: String, _ text: String, _ fill: UIColor) -> CGFloat {
        let tw = ink.measure(text, 14)
        let w = 9 + 16 + 3 + tw + 9
        ink.comicBox(c, x, y, x + w, y + 30, 15, fill, 3, 4)
        Glyphs.drawEmoji(c, icon, x + 9, y + 15 - 8, 16)
        ink.text(c, text, x + 9 + 16 + 3, y + 15, 14, Pal.INK, align: .left)
        return w
    }

    private func drawStatRow(_ c: Canvas) {
        var x = m
        let y = statRowY
        let g = game!
        x += statPill(c, x, y, "🍎", fmt(st.apples), Pal.CREAM) + 6
        x += statPill(c, x, y, "🧺", "+\(fmt(g.runApples))", Pal.c("#fef9c3")) + 6
        x += statPill(c, x, y, "🏆", fmt(g.bestHere()), Pal.c("#fde68a")) + 6

        var chips: [(String, Int, Bool)] = []
        if g.lvl("wallCushion") > 0 { chips.append(("🛡", g.cushionsLeft, g.cushionsLeft > 0)) }
        if g.lvl("wallWrap") > 0 { chips.append(("🌀", g.wrapsLeft, g.wrapsLeft > 0)) }
        if g.lvl("ghostTail") > 0 { chips.append(("👻", g.ghostLeft, g.ghostLeft > 0)) }
        if g.lvl("phoenix") > 0 { chips.append(("🔥", g.phoenixLeft, g.phoenixLeft > 0)) }
        if g.lvl("hammer") > 0 && Prestige.hasStones(st) { chips.append(("🔨", g.hammerLeft, g.hammerLeft > 0)) }
        if g.lvl("skates") > 0 && g.mech("ice") { chips.append(("⛸", g.skatesLeft, g.skatesLeft > 0)) }
        if g.lvl("heatShield") > 0 && g.mech("lava") { chips.append(("🛡", g.heatLeft, g.heatLeft > 0)) }
        if chips.isEmpty { return }

        var cw: CGFloat = 18
        for ch in chips { cw += 14 + 1 + ink.measure(fmt(ch.1), 12) + 8 }
        let avail = W - m - x
        // Çipler sığmazsa içeriği orantılı küçült (kırpma yok)
        let sc: CGFloat = cw > avail ? avail / cw : 1
        if cw > avail { cw = avail }
        ink.comicBox(c, x, y, x + cw, y + 30, 15, Pal.c("#dbeafe"), 3, 4)
        c.saveGState()
        c.clip(to: CGRect(x: x + 3, y: y, width: cw - 6, height: 34))
        c.translateBy(x: x, y: y + 15); c.scaleBy(x: sc, y: sc); c.translateBy(x: -x, y: -(y + 15))
        var cx = x + 9
        for ch in chips {
            let a: CGFloat = ch.2 ? 1 : 0.4
            let tw = ink.measure(fmt(ch.1), 12)
            let body = {
                Glyphs.drawEmoji(c, ch.0, cx, y + 15 - 7, 14)
                self.ink.text(c, fmt(ch.1), cx + 15, y + 15, 12, Pal.INK, align: .left)
            }
            if a < 1 { c.layerAlpha(a, body) } else { body() }
            cx += 14 + 1 + tw + 8
        }
        c.restoreGState()
    }

    private func drawStage(_ c: Canvas, _ t: Int) {
        // ahşap çerçeve
        ink.rrFill(c, stage.l, stage.t + 10, stage.r, stage.b + 10, 26, Pal.INK)
        ink.bordered(c, stage.l, stage.t, stage.r, stage.b, 26, Pal.c("#c58442"), 5)
        let sz = canvasRect.w
        c.saveGState()
        c.addPath(ink.roundedPath(canvasRect.l, canvasRect.t, canvasRect.r, canvasRect.b, 16))
        c.clip()
        c.translateBy(x: canvasRect.l, y: canvasRect.t)
        board.draw(c, game, st, sz, t)
        c.restoreGState()
    }

    private func pulse(_ t: Int, _ period: Double = 1100) -> CGFloat {
        0.5 + 0.5 * CGFloat(sin(Double(t) / period * 2 * .pi))
    }

    private func drawControls(_ c: Canvas, _ t: Int) {
        let g = game!
        if let r = btn["tree"] {
            let enabled = g.mode == .ready
            let ac = g.affordableCount()
            let pr = isPressed("tree") && enabled
            ink.comicBox(c, r.l, r.t, r.r, r.b, 16, Pal.c("#4ade80"), 3.5, 5, pressed: pr, alpha: enabled ? 1 : 0.55)
            let dy: CGFloat = pr ? 4 : 0
            let textCx = ac > 0 ? r.cx - 12 : r.cx
            ink.rich(c, "🌳 Yetenek Ağacı", textCx, r.cy + dy, 14, Pal.INK, 0)
            if ac > 0 {
                let label = String(ac)
                let bw = max(20, ink.measure(label, 12) + 10)
                let bx = r.r - 10 - bw
                ink.bordered(c, bx, r.cy - 10 + dy, bx + bw, r.cy + 10 + dy, 10, Pal.CREAM, 2)
                ink.text(c, label, bx + bw / 2, r.cy + dy, 12, Pal.INK)
            }
        }

        if let r = btn["replant"] {
            let finale = Prestige.finaleReady(st)
            let enabled = g.mode == .ready && (finale || Prestige.available(st))
            let pr = isPressed("replant") && enabled
            if (replantPulse || finale) && enabled {
                let p = pulse(t)
                ink.rrStroke(c, r.l - 5, r.t - 5, r.r + 5, r.b + 5, 22, Pal.a(Pal.c("#facc15"), 0.4 + 0.6 * p), 4)
            }
            ink.comicBox(c, r.l, r.t, r.r, r.b, 16, Pal.c("#fde047"), 3.5, 5, pressed: pr, alpha: enabled ? 1 : 0.5)
            ink.rich(c, finale ? "🌍 Dünya" : "🌱 Yeniden Ek", r.cx, r.cy + (pr ? 4 : 0), 14, Pal.INK, 0)
        }
        if let r = btn["shop"] {
            let enabled = g.mode == .ready
            let pr = isPressed("shop") && enabled
            ink.comicBox(c, r.l, r.t, r.r, r.b, 16, Pal.c("#bbf7d0"), 3.5, 5, pressed: pr, alpha: enabled ? 1 : 0.55)
            ink.rich(c, "🌳 Kutsal Ağaç \(st.seeds)", r.cx, r.cy + (pr ? 4 : 0), 13, Pal.INK, 0)
        }

        if g.lvl("speedGear") > 0 {
            let r = speedBarR
            if g.speedTipOn {
                let p = pulse(t)
                ink.rrStroke(c, r.l - 5, r.t - 5, r.r + 5, r.b + 5, 22, Pal.a(Pal.c("#facc15"), 0.4 + 0.6 * p), 4)
            }
            ink.comicBox(c, r.l, r.t, r.r, r.b, 18, Pal.CREAM, 3, 4)
            let items = [("speedSlow", "🐢"), ("speedNormal", "🐍"), ("speedTurbo", "🐇")]
            let modes = ["slow", "normal", "turbo"]
            for (i, item) in items.enumerated() {
                guard let b = btn[item.0] else { continue }
                let active = st.speedMode == modes[i]
                let up: CGFloat = active ? -1 : 0
                if active { ink.rrFill(c, b.l, b.t + up + 3, b.r, b.b + up + 3, 12, Pal.INK) }
                ink.bordered(c, b.l, b.t + up, b.r, b.b + up, 12, active ? Pal.c("#facc15") : .white, 2.5)
                Glyphs.drawEmoji(c, item.1, b.cx - 10, b.cy - 10 + up, 20)
            }
            if g.speedTipOn { drawSpeedTip(c, t) }
        }
    }

    private func drawSpeedTip(_ c: Canvas, _ t: Int) {
        let r = tipRect
        let bob = -4 * pulse(t, 1200)
        c.saveGState()
        c.translateBy(x: 0, y: bob)
        ink.comicBox(c, r.l, r.t, r.r, r.b, 22, Pal.c("#fef08a"), 3, 5)
        let ax = r.r - 32
        let p = CGMutablePath()
        p.move(to: CGPoint(x: ax - 9, y: r.b - 1)); p.addLine(to: CGPoint(x: ax + 9, y: r.b - 1)); p.addLine(to: CGPoint(x: ax, y: r.b + 12)); p.closeSubpath()
        ink.fillPath(c, p, Pal.c("#fef08a"))
        let ln = CGMutablePath()
        ln.move(to: CGPoint(x: ax - 9, y: r.b - 1)); ln.addLine(to: CGPoint(x: ax, y: r.b + 12)); ln.addLine(to: CGPoint(x: ax + 9, y: r.b - 1))
        ink.strokePath(c, ln, Pal.INK, 3)
        ink.rich(c, "⚡ Hız Seçici açıldı!", r.cx, r.t + 18, 12, Pal.INK, 0)
        ink.text(c, "Oyuna başlamadan önce", r.cx, r.t + 36, 12, Pal.INK)
        ink.text(c, "buradan hızı ayarla.", r.cx, r.t + 51, 12, Pal.INK)
        ink.text(c, "(kapatmak için dokun)", r.cx, r.t + 69, 10, Pal.a(Pal.INK, 0.7))
        c.restoreGState()
    }

    private func drawDpad(_ c: Canvas, _ t: Int) {
        let keys: [(String, String, Bool)] = [
            ("padUp", "↑", game.lvl("up") > 0),
            ("padLeft", "←", game.lvl("left") > 0),
            ("padDown", "↓", game.lvl("down") > 0),
            ("padRight", "→", true),
        ]
        for (id, arrow, unlocked) in keys {
            guard let r = btn[id] else { continue }
            let sh: CGFloat = (shakeUntil[id] ?? 0) > t ? (((t / 45) % 2) == 0 ? -4 : 4) : 0
            let pr = isPressed(id) && unlocked
            let fill = unlocked ? Pal.c("#ffdf5d") : Pal.c("#d6cfc2")
            let alpha: CGFloat = unlocked ? 1 : 0.85
            c.saveGState()
            c.translateBy(x: sh, y: 0)
            ink.comicBox(c, r.l, r.t, r.r, r.b, 16, fill, 3.5, unlocked ? 5 : 3, pressed: pr, alpha: alpha)
            let dy: CGFloat = pr ? 4 : 0
            if unlocked { ink.text(c, arrow, r.cx, r.cy + dy, 24, Pal.INK) }
            else { ink.rich(c, "\(arrow) 🔒", r.cx, r.cy, 18, Pal.c("#6b635b"), 0) }
            c.restoreGState()
        }
        let bottom = (btn["padLeft"]?.b ?? 0) + 14
        if H - bottom > 22 {
            ink.text(c, "Kaydır veya tuşlara bas", W / 2, bottom + 8, 12, Pal.a(Pal.INK, 0.75))
        }
    }

    // MARK: toast

    private func drawToast(_ c: Canvas, _ t: Int) {
        if toastText.isEmpty { return }
        let p = CGFloat(t - toastStart) / 2200
        if p >= 1 { toastText = ""; return }
        let alpha: CGFloat, ty: CGFloat, sc: CGFloat
        if p < 0.15 { let k = p / 0.15; alpha = k; ty = 18 * (1 - k); sc = 0.85 + 0.19 * k }
        else if p < 0.25 { let k = (p - 0.15) / 0.10; alpha = 1; ty = 0; sc = 1.04 - 0.04 * k }
        else if p < 0.85 { alpha = 1; ty = 0; sc = 1 }
        else { let k = (p - 0.85) / 0.15; alpha = 1 - k; ty = -12 * k; sc = 1 - 0.08 * k }
        var size: CGFloat = 13
        let maxW = W * 0.9 - 32
        var w = ink.richWidth(toastText, size)
        if w > maxW { size *= maxW / w; w = maxW }
        let bw = w + 32
        let bh: CGFloat = 36
        let cx = W / 2
        let top = 52 + ty
        c.saveGState()
        c.scale(sc, sc, around: cx, top + bh / 2)
        c.layerAlpha(alpha) {
            ink.comicBox(c, cx - bw / 2, top, cx + bw / 2, top + bh, bh / 2, Pal.c("#fef08a"), 3, 4)
            ink.rich(c, toastText, cx, top + bh / 2, size, Pal.INK, 0)
        }
        c.restoreGState()
    }

    // MARK: pencereler

    private func drawModal(_ c: Canvas) {
        fullDim(c, 0.7)
        let r = modalRect
        ink.comicBox(c, r.l, r.t, r.r, r.b, 22, Pal.CREAM, 4, 6)
        let title = "🗑 Her Şeyi Sıfırla?"
        ink.rich(c, title, r.l + 20 + ink.richWidth(title, 20) / 2, r.t + 20 + 15, 20, Pal.INK, 0)
        let body = layoutOf("Tüm elmaların ve açtığın yetenek ağacı sıfırlanacak, en baştan sadece sağa giderek başlayacaksın. Emin misin?",
                            14, r.w - 40, Pal.c("#231f20"), 6)
        c.saveGState(); c.translateBy(x: r.l + 20, y: r.t + 20 + 30 + 8); body.draw(at: .zero); c.restoreGState()
        for (id, label, fill) in [("mCancel", "Vazgeç", Pal.c("#e5ddd0")), ("mConfirm", "Evet, Sıfırla!", Pal.c("#f87171"))] {
            guard let b = btn[id] else { continue }
            let pr = isPressed(id)
            ink.comicBox(c, b.l, b.t, b.r, b.b, 16, fill, 3.5, 5, pressed: pr)
            ink.text(c, label, b.cx, b.cy + (pr ? 4 : 0), 14, Pal.INK)
        }
    }

    private func drawMenu(_ c: Canvas) {
        fullDim(c, 0.7)
        let r = menuRect
        ink.comicBox(c, r.l, r.t, r.r, r.b, 22, Pal.CREAM, 4, 6)
        ink.rich(c, "⏸ Duraklatıldı", r.cx, r.t + 38, 21, Pal.INK, 0)
        for l in menuLabels { ink.rich(c, l.text, l.x + ink.richWidth(l.text, l.size) / 2, l.y, l.size, Pal.INK, 0) }
        func seg(_ id: String, _ label: String, _ on: Bool) {
            guard let b = btn[id] else { return }
            let pr = isPressed(id)
            ink.comicBox(c, b.l, b.t, b.r, b.b, 14, on ? Pal.c("#fde047") : Pal.c("#fff8e7"), 3, 4, pressed: pr)
            ink.text(c, label, b.cx, b.cy + (pr ? 3 : 0), 13, Pal.INK)
        }
        seg("mSound", st.soundEnabled ? "Açık" : "Kapalı", st.soundEnabled)
        seg("mHaptic", st.hapticsEnabled ? "Açık" : "Kapalı", st.hapticsEnabled)
        for (i, n) in ["Küçük", "Normal", "Büyük"].enumerated() { seg("mSize\(i)", n, st.btnSize == i) }
        for (i, n) in ["Yavaş", "Normal", "Hızlı"].enumerated() { seg("mSw\(i)", n, st.swipeSens == i) }
        if let b = btn["mReset"] {
            let pr = isPressed("mReset")
            ink.comicBox(c, b.l, b.t, b.r, b.b, 14, Pal.c("#fca5a5"), 3, 4, pressed: pr)
            ink.rich(c, "🗑 Oyunu Sıfırla", b.cx, b.cy + (pr ? 3 : 0), 14, Pal.INK, 0)
        }
        if let b = btn["mResume"] {
            let pr = isPressed("mResume")
            ink.comicBox(c, b.l, b.t, b.r, b.b, 16, Pal.c("#4ade80"), 3.5, 5, pressed: pr)
            ink.text(c, "▶  Devam Et", b.cx, b.cy + (pr ? 4 : 0), 16, Pal.INK)
        }
    }

    private func drawReplantModal(_ c: Canvas) {
        fullDim(c, 0.7)
        let r = modalRect
        ink.comicBox(c, r.l, r.t, r.r, r.b, 22, Pal.CREAM, 4, 6)
        ink.rich(c, "🌱 Yeniden Ek?", r.cx, r.t + 35, 20, Pal.INK, 0)
        let body = layoutOf(replantText(), 14, r.w - 40, Pal.c("#231f20"), 9)
        c.saveGState(); c.translateBy(x: r.l + 20, y: r.t + 20 + 30 + 8); body.draw(at: .zero); c.restoreGState()
        for (id, label, fill) in [("mCancel", "Vazgeç", Pal.c("#e5ddd0")), ("mConfirm", "Evet, Ek!", Pal.c("#fde047"))] {
            guard let b = btn[id] else { continue }
            let pr = isPressed(id)
            ink.comicBox(c, b.l, b.t, b.r, b.b, 16, fill, 3.5, 5, pressed: pr)
            ink.text(c, label, b.cx, b.cy + (pr ? 4 : 0), 14, Pal.INK)
        }
    }

    private func drawShop(_ c: Canvas) {
        fullDim(c, 0.85)
        let r = shopRect
        ink.comicBox(c, r.l, r.t, r.r, r.b, 22, Pal.CREAM, 4, 6)
        let title = "🌳 Kutsal Ağaç"
        ink.rich(c, title, r.l + 24 + ink.richWidth(title, 20) / 2, r.t + 30, 20, Pal.INK, 0)
        let sl = "🌱 \(st.seeds) Altın Tohum"
        ink.rich(c, sl, r.r - 20 - ink.richWidth(sl, 13) / 2, r.t + 30, 13, Pal.INK, 0)
        c.saveGState()
        c.clip(to: CGRect(x: shopVp.l, y: shopVp.t, width: shopVp.w, height: shopVp.h))
        let rowH: CGFloat = 86
        for (i, u) in Prestige.ALL.enumerated() {
            let top = shopVp.t + CGFloat(i) * rowH - shopScroll
            if top > shopVp.b || top + rowH < shopVp.t { continue }
            let lv = st.lvlP(u.id)
            let maxed = lv >= u.costs.count
            let locked = Prestige.locked(st, u)
            let can = !maxed && !locked && st.seeds >= u.costs[lv]
            let fill = maxed ? Pal.c("#bbf7d0") : (locked ? Pal.c("#e5e7eb") : (can ? Pal.c("#fef08a") : .white))
            ink.comicBox(c, shopVp.l + 2, top + 2, shopVp.r - 2, top + rowH - 6, 14, fill, 3, 3)
            ink.rich(c, u.icon, shopVp.l + 28, top + 30, 22, Pal.INK, 0)
            ink.text(c, "\(u.name)  \(lv)/\(u.costs.count)", shopVp.l + 52, top + 22, 13, Pal.INK, align: .left)
            let descText: String
            if locked {
                descText = "Önce \(Prestige.MAP[u.parent ?? ""]?.name ?? "")\(u.parentMax ? " (en üst seviye)" : "") gerekir."
            } else { descText = u.desc }
            let d = layoutOf(descText, 10.5, shopVp.w - 52 - 8 - 92 - 14, Pal.a(Pal.INK, 0.85), 3)
            c.saveGState(); c.translateBy(x: shopVp.l + 52, y: top + 30); d.draw(at: .zero); c.restoreGState()
            if let b = btn["pb:" + u.id] {
                let pr = isPressed("pb:" + u.id) && can
                let bf = maxed ? Pal.c("#86efac") : (can ? Pal.c("#facc15") : Pal.c("#d6cfc2"))
                ink.comicBox(c, b.l, b.t, b.r, b.b, 12, bf, 3, 4, pressed: pr, alpha: (can || maxed) ? 1 : 0.7)
                let label = maxed ? "MAX" : (locked ? "🔒" : "🌱 \(u.costs[lv])")
                ink.rich(c, label, b.cx, b.cy + (pr ? 3 : 0), 13, Pal.INK, 0)
            }
        }
        c.restoreGState()
        if let done = btn["shopDone"] {
            let pr = isPressed("shopDone")
            ink.comicBox(c, done.l, done.t, done.r, done.b, 16, Pal.c("#4ade80"), 3.5, 5, pressed: pr)
            ink.text(c, "Tamam", done.cx, done.cy + (pr ? 4 : 0), 15, Pal.INK)
        }
    }

    // MARK: yetenek ağacı

    private func gradFillRR(_ c: Canvas, _ l: CGFloat, _ t: CGFloat, _ r: CGFloat, _ b: CGFloat, _ rad: CGFloat, _ a: String, _ bcol: String) {
        c.saveGState()
        c.addPath(ink.roundedPath(l, t, r, b, rad))
        c.clip()
        let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [Pal.c(a).cgColor, Pal.c(bcol).cgColor] as CFArray, locations: [0, 1])!
        c.drawLinearGradient(g, start: CGPoint(x: 0, y: -41), end: CGPoint(x: 0, y: 41), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        c.restoreGState()
    }

    private func drawTreeOverlay(_ c: Canvas, _ t: Int) {
        fullDim(c, 0.9)
        let p = panel
        ink.comicBox(c, p.l, p.t, p.r, p.b, 22, Pal.CREAM, 4, 6)

        // başlık bandı
        c.saveGState()
        c.addPath(ink.roundedPath(p.l + 4, p.t + 4, p.r - 4, p.b - 4, 18))
        c.clip()
        ink.fillRect(c, p.l + 4, p.t + 4, p.r - 4, hdrB, Pal.c("#ffdf5d"))
        ink.fillRect(c, p.l + 4, hdrB - 4, p.r - 4, hdrB, Pal.INK)
        c.restoreGState()

        let inL = p.l + 4
        let inR = p.r - 4
        let ty = p.t + 4 + 8 + 16
        Glyphs.drawEmoji(c, "🌳", inL + 12, ty - 11, 22)
        ink.text(c, "YETENEK AĞACI", inL + 12 + 22 + 8, ty, 19, Pal.INK, align: .left)

        let cb = btn["center"]
        if let cb = cb {
            let pr = isPressed("center")
            ink.comicBox(c, cb.l, cb.t, cb.r, cb.b, 14, Pal.CREAM, 3.5, 4, pressed: pr)
            Glyphs.drawEmoji(c, "🎯", cb.cx - 10, cb.cy - 10 + (pr ? 3 : 0), 20)
        }
        // elma bakiyesi
        let bal = fmt(st.apples)
        let bw = 9 + 18 + 4 + ink.measure(bal, 15) + 9
        let bR = (cb?.l ?? (inR - 12)) - 8
        ink.comicBox(c, bR - bw, p.t + 4 + 8 + 1, bR, p.t + 4 + 8 + 31, 15, Pal.CREAM, 3, 3)
        Glyphs.drawEmoji(c, "🍎", bR - bw + 9, p.t + 4 + 8 + 16 - 9, 18)
        ink.text(c, bal, bR - bw + 9 + 18 + 4, p.t + 4 + 8 + 16, 15, Pal.INK, align: .left)

        if let sl = sumLayout {
            c.saveGState(); c.translateBy(x: inL + 12, y: p.t + 4 + 8 + 36 + 4); sl.draw(at: .zero); c.restoreGState()
        }

        // ağaç alanı
        c.saveGState()
        ink.rrFill(c, vp.l, vp.t, vp.r, vp.b, 22, Pal.INK)
        c.addPath(ink.roundedPath(vp.l, vp.t, vp.r, vp.b, 18))
        c.clip()
        ink.fillRect(c, vp.l, vp.t, vp.r, vp.b, Pal.c("#fdf2d6"))
        let dot = Pal.c("#e3cda0")
        var gy = vp.t + 13
        while gy < vp.b {
            var gx = vp.l + 13
            while gx < vp.r { ink.fillCircle(c, gx, gy, 2, dot); gx += 26 }
            gy += 26
        }

        c.saveGState()
        c.translateBy(x: vp.l + panX, y: vp.t + panY)
        c.scaleBy(x: zoom, y: zoom)
        drawTreeEdges(c)
        drawTreeNodes(c, t)
        c.restoreGState()

        // yakınlaştırma düğmeleri
        for (id, label) in [("zoomIn", "+"), ("zoomOut", "−")] {
            guard let b = btn[id] else { continue }
            let pr = isPressed(id)
            ink.comicBox(c, b.l, b.t, b.r, b.b, 14, Pal.CREAM, 3.5, 4, pressed: pr)
            ink.text(c, label, b.cx, b.cy + (pr ? 3 : 0), 22, Pal.INK)
        }
        if hintVisible {
            let hint = "🖐 Sürükle • iki parmak: yakınlaştır • Basılı tut: toplu al"
            var size: CGFloat = 11
            var w = ink.richWidth(hint, size)
            let maxW = vp.w - 28
            if w > maxW { size *= maxW / w; w = maxW }
            ink.bordered(c, vp.l + 8, vp.b - 30, vp.l + 8 + w + 16, vp.b - 8, 11, Pal.CREAM, 2)
            ink.rich(c, hint, vp.l + 8 + 8 + w / 2, vp.b - 19, size, Pal.INK, 0)
        }
        c.restoreGState()
        ink.rrStroke(c, vp.l + 2, vp.t + 2, vp.r - 2, vp.b - 2, 20, Pal.INK, 4)

        drawDetailCard(c)

        // TEKRAR OYNA
        if let b = btn["play"] {
            let pr = isPressed("play")
            ink.comicBox(c, b.l, b.t, b.r, b.b, 16, Pal.c("#4ade80"), 3.5, 5, pressed: pr)
            ink.rich(c, "TEKRAR OYNA ▶", b.cx, b.cy + (pr ? 4 : 0), 19, Pal.INK, 0)
        }
    }

    private func drawTreeEdges(_ c: Canvas) {
        let g = game!
        for sk in Tree.ALL {
            guard let par = sk.parent, g.isVisible(sk), let pn = Tree.MAP[par] else { continue }
            let unlocked = g.lvl(sk.id) > 0
            let aff = !unlocked && st.apples >= g.cost(sk)
            let midY = (pn.y + sk.y) / 2
            let path = CGMutablePath()
            path.move(to: CGPoint(x: pn.x, y: pn.y))
            path.addCurve(to: CGPoint(x: sk.x, y: sk.y), control1: CGPoint(x: pn.x, y: midY), control2: CGPoint(x: sk.x, y: midY))
            ink.strokePath(c, path, Pal.INK, 13, round: true)
            ink.strokePath(c, path, unlocked ? Pal.c("#4ade80") : (aff ? Pal.c("#facc15") : Pal.c("#d6cfc2")), 6, round: true)
        }
    }

    private func drawTreeNodes(_ c: Canvas, _ t: Int) {
        let g = game!
        for sk in Tree.ALL {
            if !g.isVisible(sk) { continue }
            let sx = sk.x * zoom + panX
            let sy = sk.y * zoom + panY
            if sx < -90 * zoom || sy < -120 * zoom || sx > vp.w + 90 * zoom || sy > vp.h + 120 * zoom { continue }

            let lvl = g.lvl(sk.id)
            let isMax = lvl >= sk.maxLevel
            let cost = g.cost(sk)
            let canBuy = !isMax && st.apples >= cost
            let sel = selected == sk.id

            c.saveGState()
            c.translateBy(x: sk.x, y: sk.y)
            if let an = nodeAnim[sk.id] {
                let k = CGFloat(t - an.1) / (an.0 == "p" ? 380 : 300)
                if k >= 1 {
                    nodeAnim.removeValue(forKey: sk.id)
                } else if an.0 == "p" {
                    let sc: CGFloat, rot: CGFloat
                    if k < 0.4 { sc = 1 + 0.28 * (k / 0.4) }
                    else if k < 0.75 { sc = 1.28 - 0.33 * ((k - 0.4) / 0.35) }
                    else { sc = 0.95 + 0.05 * ((k - 0.75) / 0.25) }
                    if k < 0.4 { rot = -5 * (k / 0.4) }
                    else if k < 0.75 { rot = -5 + 8 * ((k - 0.4) / 0.35) }
                    else { rot = 3 * (1 - (k - 0.75) / 0.25) }
                    c.scaleBy(x: sc, y: sc); c.rotateDeg(rot)
                } else {
                    let dx: CGFloat
                    if k < 0.25 { dx = -7 * (k / 0.25) }
                    else if k < 0.5 { dx = -7 + 14 * ((k - 0.25) / 0.25) }
                    else if k < 0.75 { dx = 7 - 11 * ((k - 0.5) / 0.25) }
                    else { dx = -4 * (1 - (k - 0.75) / 0.25) }
                    c.translateBy(x: dx, y: 0)
                }
            }

            // gölge
            ink.rrFill(c, -41, -41 + 6, 41, 41 + 6, 22, Pal.INK)
            if canBuy { ink.rrStroke(c, -43.5, -43.5, 43.5, 43.5, 24.5, Pal.a(Pal.c("#facc15"), 0.75), 5) }
            // gövde
            if isMax { gradFillRR(c, -41, -41, 41, 41, 22, "#86efac", "#4ade80") }
            else if canBuy { gradFillRR(c, -41, -41, 41, 41, 22, "#fef08a", "#facc15") }
            else if lvl > 0 { gradFillRR(c, -41, -41, 41, 41, 22, "#bae6fd", "#7dd3fc") }
            else { ink.rrFill(c, -41, -41, 41, 41, 22, Pal.c("#e5ddd0")) }
            ink.rrStroke(c, -39, -39, 39, 39, 20, Pal.INK, 4)
            if sel { ink.rrStroke(c, -46, -46, 46, 46, 27, Pal.c("#38bdf8"), 4) }

            // ikon + bedel
            Glyphs.drawSkillIcon(c, sk.id, -18, -30, 36)
            let label = isMax ? "MAKS ✓" : "🍎 \(fmt(cost))"
            let lw = ink.richWidth(label, 10) + 12
            ink.bordered(c, -lw / 2, 12, lw / 2, 29, 6, .white, 2)
            ink.rich(c, label, 0, 20.5, 10, Pal.INK, 0)

            // seviye rozeti
            if sk.maxLevel > 1 {
                let txt = "\(lvl)/\(sk.maxLevel)"
                let bw = ink.measure(txt, 10) + 12
                ink.bordered(c, 41 + 10 - bw, -41 - 10, 41 + 10, -41 - 10 + 18, 9, Pal.CREAM, 2)
                ink.text(c, txt, 41 + 10 - bw / 2, -41 - 10 + 9, 10, Pal.INK)
            }

            // ad etiketi
            let nm = sk.shortName
            let nw = ink.measure(nm, 11) + 16
            ink.rrFill(c, -nw / 2, 41 + 4 + 2, nw / 2, 41 + 24 + 2, 8, Pal.INK)
            ink.bordered(c, -nw / 2, 41 + 4, nw / 2, 41 + 24, 8, Pal.CREAM, 2)
            ink.text(c, nm, 0, 41 + 14, 11, Pal.INK)
            c.restoreGState()
        }
    }

    private func drawDetailCard(_ c: Canvas) {
        let g = game!
        let sk = Tree.MAP[selected] ?? Tree.ALL[0]
        let lvl = g.lvl(sk.id)
        let isMax = lvl >= sk.maxLevel
        let cost = g.cost(sk)
        let canBuy = !isMax && st.apples >= cost

        let l = vp.l
        let r = vp.r
        ink.comicBox(c, l, cardT, r, cardB, 22, Pal.c("#fffdf7"), 4, 5)
        let x0 = l + 16
        let y0 = cardT + 16

        ink.bordered(c, x0, y0, x0 + 48, y0 + 48, 16, Pal.c("#fef08a"), 3)
        Glyphs.drawSkillIcon(c, sk.id, x0 + 7, y0 + 7, 34)

        let nx = x0 + 48 + 12
        ink.text(c, sk.name, nx, y0 + 12, 16, Pal.INK, align: .left)
        let nameW = ink.measure(sk.name, 16)
        let chip = isMax ? "MAKS" : "Svy \(lvl)/\(sk.maxLevel)"
        let cw = ink.measure(chip, 11) + 14
        var chipX = nx + nameW + 8
        var chipY = y0 + 3
        if chipX + cw > r - 16 { chipX = nx; chipY = y0 + 22 }
        ink.bordered(c, chipX, chipY, chipX + cw, chipY + 18, 8, Pal.c("#e0f2fe"), 2)
        ink.text(c, chip, chipX + cw / 2, chipY + 9, 11, Pal.INK)
        let branchY = chipY == y0 + 22 ? y0 + 42 : y0 + 34
        ink.text(c, sk.branch, nx, branchY, 11, Pal.c("#b45309"), align: .left)

        if let d = descLayout {
            c.saveGState(); c.translateBy(x: x0, y: y0 + 48 + 8); d.draw(at: .zero); c.restoreGState()
        }

        let dY = cardB - 16 - 34 - 8
        ink.line(c, x0, dY, r - 16, dY, Pal.a(Pal.INK, 0.2), 2, dash: [5, 4])

        let costLabel = isMax ? "Tamamlandı! ✓" : "Bedel: 🍎 \(fmt(cost))"
        ink.richLeft(c, costLabel, x0, cardB - 16 - 17, 14, Pal.INK)

        if let b = btn["buy"] {
            let pr = isPressed("buy") && canBuy
            let fill = isMax ? Pal.c("#86efac") : (canBuy ? Pal.c("#facc15") : Pal.c("#e5ddd0"))
            let label = isMax ? "Açık" : (canBuy ? "Geliştir! ✨" : "\(fmt(cost - st.apples)) 🍎 Eksik")
            let need = ink.richWidth(label, 12) + 28
            let bl = need > b.w ? b.r - need : b.l
            ink.comicBox(c, bl, b.t, b.r, b.b, 16, fill, 3.5, 5, pressed: pr, alpha: (isMax || !canBuy) ? 0.9 : 1)
            ink.rich(c, label, (bl + b.r) / 2, b.cy + (pr ? 4 : 0), 12, Pal.INK, 0)
        }
    }

    // MARK: DOKUNMA

    private func hit(_ x: CGFloat, _ y: CGFloat) -> String? {
        for id in btnOrder.reversed() { if btn[id]!.has(x, y) { return id } }
        return nil
    }

    private func pt(_ t: UITouch) -> CGPoint {
        let p = t.location(in: self)
        return CGPoint(x: p.x - ox, y: p.y - oy)
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        for t in touches.sorted(by: { $0.timestamp < $1.timestamp }) {
            let pid = nextPid; nextPid += 1
            touchIds[ObjectIdentifier(t)] = pid
            activeTouches.append(t)
            let p = pt(t)
            dispatch(activeTouches.count == 1 ? .down : .pointerDown, pid, p.x, p.y)
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        for t in touches {
            guard let pid = touchIds[ObjectIdentifier(t)] else { continue }
            let p = pt(t)
            dispatch(.move, pid, p.x, p.y)
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        for t in touches {
            guard let pid = touchIds[ObjectIdentifier(t)] else { continue }
            let p = pt(t)
            let last = activeTouches.count <= 1
            dispatch(last ? .up : .pointerUp, pid, p.x, p.y)
            touchIds.removeValue(forKey: ObjectIdentifier(t))
            activeTouches.removeAll { $0 === t }
        }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        for t in touches {
            guard let pid = touchIds[ObjectIdentifier(t)] else { continue }
            let p = pt(t)
            dispatch(.cancel, pid, p.x, p.y)
            touchIds.removeValue(forKey: ObjectIdentifier(t))
            activeTouches.removeAll { $0 === t }
        }
    }

    private func dispatch(_ a: Act, _ pid: Int, _ x: CGFloat, _ y: CGFloat) {
        if cineKind != 0 {
            if a == .up && cineReady() { closeCine() }
            return
        }
        if anyModal() { modalTouch(a, pid, x, y); return }
        if game.mode == .tree { treeTouch(a, pid, x, y); return }
        mainTouch(a, pid, x, y)
    }

    private func modalTouch(_ a: Act, _ pid: Int, _ x: CGFloat, _ y: CGFloat) {
        switch a {
        case .down, .pointerDown:
            if let id = hit(x, y) { pressedPtr[pid] = id }
            shopDownY = y; shopDragging = false
        case .move:
            if shopOpen && !confirmOpen {
                if !shopDragging && abs(y - shopDownY) > 10 { shopDragging = true; pressedPtr.removeAll() }
                if shopDragging {
                    shopScroll = min(max(shopScroll - (y - shopDownY), 0), shopMax)
                    shopDownY = y
                }
            }
        case .up, .pointerUp:
            let id = pressedPtr.removeValue(forKey: pid)
            if !shopDragging, let id = id, hit(x, y) == id { modalClick(id) }
            shopDragging = false
        case .cancel:
            pressedPtr.removeAll(); shopDragging = false
        }
    }

    private func modalClick(_ id: String) {
        if menuOpen && !confirmOpen {
            if id == "mResume" { closeMenu() }
            else if id == "mReset" { confirmOpen = true }
            else if id == "mSound" {
                st.soundEnabled.toggle()
                Sfx.shared.enabled = st.soundEnabled
                Store.save(st)
                if st.soundEnabled { Sfx.shared.pop() }
            } else if id == "mHaptic" {
                st.hapticsEnabled.toggle()
                Store.save(st)
                haptic(20)
            } else if id.hasPrefix("mSize") {
                st.btnSize = Int(String(id.last!)) ?? 0; Store.save(st); Sfx.shared.pop()
            } else if id.hasPrefix("mSw") {
                st.swipeSens = Int(String(id.last!)) ?? 1; Store.save(st); Sfx.shared.pop(); haptic(10)
            }
            return
        }
        if shopOpen && !confirmOpen {
            if id == "shopDone" { closeShop() }
            else if id.hasPrefix("pb:") {
                let pid = String(id.dropFirst(3))
                if Prestige.buy(st, pid) {
                    Sfx.shared.pop(); haptic(15)
                    save()
                } else { Sfx.shared.nope(); hapticNope() }
            }
            return
        }
        if replantOpen {
            if id == "mCancel" { replantOpen = false }
            else if id == "mConfirm" {
                replantOpen = false
                let gain = Prestige.doPrestige(st)
                if gain > 0 {
                    replantPulse = false
                    Store.save(st)
                    row2Checked = false
                    game = Game(st, host: self)
                    game.startRun()
                    toast(st.chaos ? "🌱 +\(gain) Altın Tohum! 🌀 Karışık harita: \(Prestige.mixLabel(st))"
                                   : "🌱 +\(gain) Altın Tohum! Yeni bahçe, yeni başlangıç!")
                    shopScroll = 0
                    if st.chaosIntro { startCine(1) } else { shopOpen = true }
                }
            }
            return
        }
        if id == "mCancel" { confirmOpen = false }
        else if id == "mConfirm" {
            confirmOpen = false
            menuOpen = false
            menuPaused = false
            Store.clear()
            st = GameState()
            Sfx.shared.enabled = st.soundEnabled
            game = Game(st, host: self)
            toast("🗑 Oyun sıfırlandı! Yeni macera başlıyor!")
            game.startRun()
        }
    }

    // ---- ana ekran ----
    private func mainTouch(_ a: Act, _ pid: Int, _ x: CGFloat, _ y: CGFloat) {
        switch a {
        case .down, .pointerDown:
            let id = hit(x, y)
            if let id = id, id.hasPrefix("pad") {
                dpadPress(id)
                pressedUntil[id] = nowMs() + 110
                pressedPtr[pid] = id
            } else if let id = id {
                pressedPtr[pid] = id
            } else if canvasRect.has(x, y) {
                game.resumePlay(nowMs())
                swipePtr = pid
                swipeX = x; swipeY = y
            }
        case .move:
            if pid == swipePtr {
                let dx = x - swipeX
                let dy = y - swipeY
                if hypot(dx, dy) > swipeThreshold() {
                    let r = abs(dx) > abs(dy)
                        ? game.queueDirection(dx > 0 ? 1 : -1, 0, nowMs())
                        : game.queueDirection(0, dy > 0 ? 1 : -1, nowMs())
                    if r == "ok" && !st.swipeUsed { st.swipeUsed = true; Store.save(st) }
                    swipeX = x; swipeY = y
                }
            }
        case .up, .pointerUp, .cancel:
            if pid == swipePtr || a == .cancel { swipePtr = -1 }
            let id = pressedPtr.removeValue(forKey: pid)
            if a == .cancel { pressedPtr.removeAll(); return }
            if let id = id, !id.hasPrefix("pad"), hit(x, y) == id { click(id) }
        }
    }

    private func dpadPress(_ id: String) {
        let r: String
        switch id {
        case "padRight": r = game.queueDirection(1, 0, nowMs())
        case "padDown": r = game.queueDirection(0, 1, nowMs())
        case "padUp": r = game.queueDirection(0, -1, nowMs())
        case "padLeft": r = game.queueDirection(-1, 0, nowMs())
        default: r = "ignored"
        }
        if r == "ok" { haptic(12) }
        else {
            hapticNope()
            shakeUntil[id] = nowMs() + 280
        }
    }

    private func click(_ id: String) {
        switch id {
        case "menu":
            if game.mode != .tree { openMenu() }
        case "tree":
            if game.mode == .ready { openTree(fromDeath: false) }
        case "replant":
            if game.mode == .ready && Prestige.finaleReady(st) { startCine(2) }
            else if game.mode == .ready && Prestige.available(st) { replantPulse = false; replantOpen = true }
        case "shop":
            if game.mode == .ready { shopScroll = 0; shopOpen = true }
        case "tip":
            game.dismissSpeedTip()
        case "speedSlow", "speedNormal", "speedTurbo":
            st.speedMode = id == "speedSlow" ? "slow" : (id == "speedTurbo" ? "turbo" : "normal")
            game.dismissSpeedTip()
            Sfx.shared.pop()
            switch st.speedMode {
            case "turbo": toast("🐇 TURBO AÇIK! Yılan çok daha hızlı, elmalar +%\([0, 10, 20, 50][game.lvl("speedGear")]) değerli")
            case "slow": toast("🐢 Yavaş mod açık")
            default: toast("🐍 Normal hız")
            }
            Store.save(st)
        default: break
        }
    }

    // ---- yetenek ağacı dokunma ----
    private func nodeAt(_ x: CGFloat, _ y: CGFloat) -> String? {
        let wx = (x - vp.l - panX) / zoom
        let wy = (y - vp.t - panY) / zoom
        var best: String?
        for sk in Tree.ALL {
            if !game.isVisible(sk) { continue }
            if abs(wx - sk.x) <= 41 && abs(wy - sk.y) <= 41 { best = sk.id }
        }
        return best
    }

    private func cancelLong() {
        longWork?.cancel()
        longWork = nil
    }

    private func scheduleLong(_ onFire: @escaping () -> Void) {
        cancelLong()
        longFired = false
        let w = DispatchWorkItem { [weak self] in
            self?.longWork = nil
            self?.longFired = true
            onFire()
        }
        longWork = w
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.38, execute: w)
    }

    private func zoomAt(_ cx: CGFloat, _ cy: CGFloat, _ factor: CGFloat) {
        hintVisible = false
        let px = cx - vp.l
        let py = cy - vp.t
        let nz = min(max(zoom * factor, ZMIN), ZMAX)
        let k = nz / zoom
        panX = px - (px - panX) * k
        panY = py - (py - panY) * k
        zoom = nz
    }

    private func treeTouch(_ a: Act, _ pid: Int, _ x: CGFloat, _ y: CGFloat) {
        switch a {
        case .down:
            if let id = hit(x, y) {
                pressedPtr[pid] = id
                if id == "buy" { scheduleLong { [weak self] in self?.buyMax(self?.selected ?? "") } }
            } else if vp.has(x, y) {
                panning = true
                panPtr = pid
                panLastX = x; panLastY = y
                panTotal = 0
                downNode = nodeAt(x, y)
                longFired = false
                if let dn = downNode { scheduleLong { [weak self] in self?.buyMaxNode(dn) } }
            }
        case .pointerDown:
            if activeTouches.count == 2 {
                let p0 = pt(activeTouches[0])
                if vp.has(p0.x, p0.y) {
                    cancelLong()
                    panning = false
                    pinching = true
                    let p1 = pt(activeTouches[1])
                    pinchDist = hypot(p0.x - p1.x, p0.y - p1.y)
                    downNode = nil
                    return
                }
            }
            if let id = hit(x, y) { pressedPtr[pid] = id }
        case .move:
            if pinching && activeTouches.count >= 2 {
                let p0 = pt(activeTouches[0]), p1 = pt(activeTouches[1])
                let d = hypot(p0.x - p1.x, p0.y - p1.y)
                if pinchDist > 0 { zoomAt((p0.x + p1.x) / 2, (p0.y + p1.y) / 2, d / pinchDist) }
                pinchDist = d
            } else if panning && pid == panPtr {
                panTotal += hypot(x - panLastX, y - panLastY)
                if panTotal > slop {
                    if downNode != nil || longWork != nil { cancelLong(); downNode = nil }
                    hintVisible = false
                    panX += x - panLastX
                    panY += y - panLastY
                }
                panLastX = x; panLastY = y
            }
        case .pointerUp:
            if pinching && activeTouches.count <= 2 {
                pinching = false
                panning = false
                pinchDist = 0
            }
            pressedPtr.removeValue(forKey: pid)
        case .up:
            cancelLong()
            let id = pressedPtr.removeValue(forKey: pid)
            if let id = id {
                if !longFired && hit(x, y) == id { treeClick(id) }
            } else if panning && panTotal <= slop && !longFired {
                if let n = nodeAt(x, y), n == downNode { tapNode(n) }
            }
            panning = false
            pinching = false
            downNode = nil
            longFired = false
            pressedPtr.removeAll()
        case .cancel:
            cancelLong()
            panning = false; pinching = false; downNode = nil; pressedPtr.removeAll()
        }
    }

    private func treeClick(_ id: String) {
        switch id {
        case "play": game.startRun()
        case "center":
            var best: Skill?
            var bc = Int.max
            for s in Tree.ALL {
                if !game.isVisible(s) || game.lvl(s.id) >= s.maxLevel { continue }
                let c = game.cost(s)
                if c < bc { bc = c; best = s }
            }
            if let b = best { selected = b.id }
            centerTree()
        case "zoomIn": zoomAt(vp.cx, vp.cy, 1.25)
        case "zoomOut": zoomAt(vp.cx, vp.cy, 0.8)
        case "buy": tryBuy(selected)
        default: break
        }
    }

    private func tapNode(_ id: String) {
        // dokunmatikte ilk dokunuş seçer, ikinci dokunuş satın alır
        if selected != id { selected = id; return }
        tryBuy(id)
    }

    private func tryBuy(_ id: String) {
        guard let sk = Tree.MAP[id], game.isVisible(sk) else { return }
        let l = game.lvl(id)
        if l >= sk.maxLevel { return }
        let c = game.cost(sk)
        if st.apples < c {
            Sfx.shared.nope()
            nodeAnim[id] = ("n", nowMs())
            return
        }
        st.apples -= c
        st.skills[id] = l + 1
        Sfx.shared.pop()
        Store.save(st)
        nodeAnim[id] = ("p", nowMs())
    }

    private func buyMaxNode(_ id: String) {
        selected = id
        buyMax(id)
    }

    private func buyMax(_ id: String) {
        var n = 0
        while game.buyOnce(id) { n += 1 }
        if n > 0 {
            Sfx.shared.pop()
            Store.save(st)
            nodeAnim[id] = ("p", nowMs())
            toast("⬆ \(Tree.MAP[id]?.shortName ?? id): +\(n) seviye alındı!")
        } else {
            Sfx.shared.nope()
        }
    }
}
