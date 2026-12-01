import UIKit

enum Mode { case ready, playing, paused, bonked, tree }

struct Pt: Equatable {
    var x: Int
    var y: Int
}

struct Dir: Equatable {
    let x: Int
    let y: Int
}

final class Apple {
    var x: Int
    var y: Int
    let isGolden: Bool
    let isGem: Bool
    var hp: Int
    let maxHp: Int
    var hitFlash: CGFloat = 0
    var poison = 0
    var popScale: CGFloat = 0.1
    let bobOffset = CGFloat.random(in: 0..<(2 * .pi))
    var pull: CGFloat = 0
    var dead = false

    init(_ x: Int, _ y: Int, golden: Bool, gem: Bool, hp: Int, maxHp: Int) {
        self.x = x; self.y = y; isGolden = golden; isGem = gem; self.hp = hp; self.maxHp = maxHp
    }
}

struct Particle {
    var x: CGFloat, y: CGFloat, vx: CGFloat, vy: CGFloat
    let r: CGFloat
    let color: UIColor
    let stroke: Bool
    var life: CGFloat
    let decay: CGFloat
}

struct FloatText {
    var x: CGFloat, y: CGFloat
    let text: String
    let color: UIColor
    let size: CGFloat
    var life: CGFloat
}

struct Bolt {
    let pts: [CGPoint]
    var life: CGFloat
}

final class Lava {
    let cells: [(Int, Int)]
    var t: Int
    let warn: Int
    let hot: Int
    init(cells: [(Int, Int)], t: Int, warn: Int, hot: Int) { self.cells = cells; self.t = t; self.warn = warn; self.hot = hot }
}

protocol GameHost: AnyObject {
    func save()
    func toast(_ msg: String)
    func openTree(fromDeath: Bool)
    func closeTree()
}

/// Oyun motoru: Android sürümündeki tüm kuralların birebir Swift karşılığı.
final class Game {
    let st: GameState
    private weak var host: GameHost?

    // ---- genel durum ----
    var mode: Mode = .ready
    var gridSize = 12
    var newRecord = false
    var lastRunMsg = ""
    var recordMsg = ""

    var snake: [Pt] = []
    var prevSnake: [Pt] = []
    var dir = Dir(x: 1, y: 0)
    private var inputQueue: [Dir] = []
    var startRow = 6
    var startCol = 2

    var apples: [Apple] = []
    var particles: [Particle] = []
    var floatTexts: [FloatText] = []
    var bolts: [Bolt] = []

    var runApples = 0
    var runEatenCount = 0
    var cushionsLeft = 0
    var wrapsLeft = 0
    var ghostLeft = 0
    var guardMax = 0
    var phoenixLeft = 0
    private var goldRushLeft = 0
    private var orchardTimer = 0
    private var lightningTimer = 0
    private var lastManualTick = -99
    var ghostSteps = 0
    private var tickCount = 0
    private var lastEatTick = -99
    private var combo = 0
    private var slowTicks = 0
    private var trimPending = 0
    private var growPending = 0

    // ---- bölüm mekanikleri ----
    var stones: [Pt] = []
    var iceCells = Set<Int>() // anahtar: y * 100 + x
    var hammerLeft = 0
    var skatesLeft = 0
    var heatLeft = 0
    private var slipCool = 0
    var lavaBlobs: [Lava] = []
    var crystals: [Pt] = []
    var echoTimer = 0
    var interestOwed = false
    var garden: String { st.garden() }

    var eatSquashTimer: CGFloat = 0
    var bonkTimer: CGFloat = 0
    var bonkWord = "KÜT!"
    var bonkX = 6
    var bonkY = 6
    var screenShake: CGFloat = 0

    private var tickAccum: CGFloat = 0
    var bgDirty = true
    var speedTipOn = false
    var inputLockUntil = 0
    private var lastLockedMsg = 0

    init(_ st: GameState, host: GameHost) {
        self.st = st
        self.host = host
    }

    func lvl(_ id: String) -> Int { st.lvl(id) }
    func bestHere() -> Int { st.bestBy[st.mapKey()] ?? 0 }
    func mech(_ m: String) -> Bool { st.mech(m) }

    // ---- yetenek yardımcıları ----
    func isVisible(_ s: Skill) -> Bool {
        Prestige.branchOpen(st, s.branch) && (s.parent == nil || lvl(s.parent!) > 0)
    }

    func cost(_ s: Skill) -> Int {
        let l = lvl(s.id)
        if l >= s.maxLevel { return Int.max }
        let base = Double(l < s.costs.count ? s.costs[l] : s.costs.last!)
        let hiked = (base > 500 ? base * pow(base / 500, 0.5) : base) * Prestige.costInflation(st)
        let disc = min(0.45, 0.03 * Double(lvl("discount")) + 0.03 * Double(st.lvlP("bargain")))
        return max(1, Int(ceil(hiked * (1 - disc))))
    }

    func affordableCount() -> Int {
        Tree.ALL.filter { isVisible($0) && lvl($0.id) < $0.maxLevel && cost($0) <= st.apples }.count
    }

    func canWrap() -> Bool { wrapsLeft > 0 }
    func canCushion() -> Bool { cushionsLeft > 0 }
    func canGhost() -> Bool { ghostLeft > 0 }

    private func gridSizeNow() -> Int { 12 + lvl("wideField") * 3 }

    func tickRate() -> CGFloat {
        let gear = lvl("speedGear")
        var base: CGFloat = 4.6 + CGFloat(gear) * 0.9
        if gear > 0 {
            if st.speedMode == "slow" { base *= 0.72 }
            else if st.speedMode == "turbo" { base *= 1.42 }
        }
        if slowTicks > 0 { base *= 0.7 }
        return base
    }

    private func maxApplesOnBoard() -> Int {
        let hasVertical = lvl("down") > 0 || lvl("up") > 0
        return (hasVertical ? 2 : 3) + lvl("moreApples")
    }

    func isDirUnlocked(_ dx: Int, _ dy: Int) -> Bool {
        if dx == 1 && dy == 0 { return true }
        if dx == 0 && dy == 1 { return lvl("down") > 0 }
        if dx == 0 && dy == -1 { return lvl("up") > 0 }
        if dx == -1 && dy == 0 { return lvl("left") > 0 }
        return false
    }

    func magnetRadius() -> CGFloat {
        let table: [CGFloat] = [0, 1, 1.5, 2]
        let l = lvl("magnet")
        let m = l < table.count ? table[l] : 0
        return m > 0 ? m + 0.5 * CGFloat(st.lvlP("magnetP")) : 0
    }

    /// Mağara'da yılanın etrafındaki görüş yarıçapı (kare).
    func caveR() -> CGFloat {
        3.6 + CGFloat(lvl("lantern")) + (echoTimer > 0 ? 1.5 * CGFloat(lvl("echo")) : 0)
    }

    // ---- yeni tur ----
    func startRun() {
        host?.closeTree()
        st.runs += 1
        gridSize = gridSizeNow()
        startRow = gridSize / 2
        startCol = 2

        snake = [Pt(x: startCol, y: startRow), Pt(x: startCol - 1, y: startRow), Pt(x: startCol - 2, y: startRow)]
        prevSnake = snake
        dir = Dir(x: 1, y: 0)
        inputQueue.removeAll()

        apples.removeAll(); particles.removeAll(); floatTexts.removeAll(); bolts.removeAll()
        runApples = 0
        runEatenCount = 0
        guardMax = max(1, lvl("startKit")) + st.lvlP("bag")
        cushionsLeft = lvl("wallCushion") > 0 ? guardMax : 0
        wrapsLeft = lvl("wallWrap") > 0 ? guardMax : 0
        ghostLeft = lvl("ghostTail") > 0 ? guardMax : 0
        hammerLeft = (lvl("hammer") > 0 && Prestige.hasStones(st)) ? guardMax : 0
        skatesLeft = (lvl("skates") > 0 && mech("ice")) ? guardMax : 0
        heatLeft = (lvl("heatShield") > 0 && mech("lava")) ? guardMax : 0
        slipCool = 0
        echoTimer = 0
        phoenixLeft = lvl("phoenix") + st.lvlP("phoenixP")
        goldRushLeft = 0; orchardTimer = 0; lightningTimer = 0; lastManualTick = -99
        ghostSteps = 0
        tickCount = 0; lastEatTick = -99; combo = 0; slowTicks = 0; trimPending = 0
        growPending = 0
        eatSquashTimer = 0
        bonkTimer = 0
        screenShake = 0
        tickAccum = 0
        newRecord = false
        bgDirty = true
        mode = .ready

        placeIce()
        placeStones()
        placeLava()
        placeCrystals()
        spawnInitialApples()
        let intLvl = lvl("interest")
        if intLvl > 0 && interestOwed {
            interestOwed = false
            let bonus = min(Int((Double(st.apples) * 0.004 * Double(intLvl)).rounded(.down)), 6000 * intLvl)
            if bonus > 0 {
                st.apples += bonus
                st.totalApplesCollected += bonus
                st.eraApples += bonus
                floatText(startCol, max(0, startRow - 1), "🏦 Faiz +\(fmt(bonus))", Pal.c("#86efac"), 17)
            }
        }
        speedTipOn = lvl("speedGear") > 0 && !st.speedTipDone
        host?.save()
    }

    func dismissSpeedTip() {
        if st.speedTipDone || lvl("speedGear") <= 0 { return }
        st.speedTipDone = true
        speedTipOn = false
        host?.save()
    }

    // ---- elma doğurma ----
    private func isOccupied(_ x: Int, _ y: Int) -> Bool {
        snake.contains { $0.x == x && $0.y == y } || apples.contains { $0.x == x && $0.y == y } ||
            stones.contains { $0.x == x && $0.y == y } || (!lavaBlobs.isEmpty && lavaBlobAt(x, y) != nil)
    }

    private func luck(_ p: Double) -> Double {
        let table: [Double] = [0.0, 0.03, 0.06, 0.12]
        let l = lvl("luckyClover")
        return min(0.95, p * (1 + (l < table.count ? table[l] : 0)))
    }

    private func appleBaseHp() -> Int {
        let div = 4 + lvl("softApples") * 2
        return min(100, 1 + Int(pow(Double(runEatenCount) / Double(div), 0.8).rounded(.down)))
    }

    private func createApple(_ x: Int, _ y: Int, forceGolden: Bool = false) -> Apple {
        let golden = forceGolden || Double.random(in: 0..<1) < luck(Double(lvl("goldenApple")) * 0.02 + Double(st.lvlP("goldP")) * 0.01)
        let gem = !golden && Double.random(in: 0..<1) < luck(Double(lvl("gemApple")) * 0.008)
        var hp = appleBaseHp()
        if golden { hp *= 2 }
        if gem { hp *= 3 }
        return Apple(x, y, golden: golden, gem: gem, hp: hp, maxHp: hp)
    }

    private func spawnInitialApples() {
        let hasDown = lvl("down") > 0
        let hasUp = lvl("up") > 0
        let hasLeft = lvl("left") > 0
        let target = maxApplesOnBoard()

        if !hasDown && !hasUp {
            var cols: [Int] = []
            var x = startCol + 2
            while x < gridSize - 1 { cols.append(x); x += 1 }
            let count = min(target, cols.count)
            if count <= 0 { return }
            let step = max(1, cols.count / count)
            for i in 0..<count {
                let col = cols[min(cols.count - 1, i * step)]
                if !isOccupied(col, startRow) { apples.append(createApple(col, startRow)) }
            }
            return
        }

        if hasDown && !hasUp && !hasLeft {
            let firstX = min(gridSize - 2, startCol + 3 + Int.random(in: 0..<3))
            if !isOccupied(firstX, startRow) { apples.append(createApple(firstX, startRow)) }
        }
        maintainApples()
    }

    @discardableResult
    private func spawnSmartApple() -> Bool {
        if apples.count >= maxApplesOnBoard() + 12 { return false }
        let hasDown = lvl("down") > 0
        let hasUp = lvl("up") > 0
        let hasLeft = lvl("left") > 0
        let hasWrap = lvl("wallWrap") > 0
        let head = snake[0]

        for _ in 0..<80 {
            let x: Int
            let y: Int
            if !hasDown && !hasUp {
                y = startRow
                let minX = min(gridSize - 1, head.x + 1)
                if minX >= gridSize { return false }
                x = minX + Int.random(in: 0..<(gridSize - minX))
            } else if hasDown && !hasUp && !hasLeft && !hasWrap {
                let minX = min(gridSize - 1, head.x)
                let minY = min(gridSize - 1, head.y)
                x = minX + Int.random(in: 0..<(gridSize - minX))
                y = minY + Int.random(in: 0..<(gridSize - minY))
            } else if hasDown && hasUp && !hasLeft && !hasWrap {
                let minX = min(gridSize - 1, head.x)
                x = minX + Int.random(in: 0..<(gridSize - minX))
                y = Int.random(in: 0..<gridSize)
            } else {
                x = Int.random(in: 0..<gridSize)
                y = Int.random(in: 0..<gridSize)
            }
            if !isOccupied(x, y) {
                apples.append(createApple(x, y))
                return true
            }
        }
        return false
    }

    private func maintainApples() {
        let target = maxApplesOnBoard()
        var guardN = 0
        while apples.count < target && guardN < 12 {
            if !spawnSmartApple() { break }
            guardN += 1
        }
    }

    // =========================================================================================
    // BÖLÜM MEKANİKLERİ
    // =========================================================================================
    private func stoneMax() -> Int { max(4, jround(Double(gridSize * gridSize) * 0.25) - 2 * lvl("quarry")) }
    private func stoneTarget() -> Int { min(stoneMax(), 3 + appleBaseHp() * 2) }

    /// Yeni taş bahçeyi kapatıp elmaları/yılanı hapsetmesin: boş hücrelerin >%85'i bağlı kalmalı.
    private func stoneKeepsOpen(_ sx: Int, _ sy: Int) -> Bool {
        var blocked = Set<Int>()
        for s in stones { blocked.insert(s.y * 100 + s.x) }
        blocked.insert(sy * 100 + sx)
        let total = gridSize * gridSize - blocked.count
        let hx = snake.isEmpty ? startCol : snake[0].x
        let hy = snake.isEmpty ? startRow : snake[0].y
        var seen = Set<Int>()
        seen.insert(hy * 100 + hx)
        var stack: [(Int, Int)] = [(hx, hy)]
        let dx = [1, -1, 0, 0]
        let dy = [0, 0, 1, -1]
        while let c = stack.popLast() {
            for i in 0..<4 {
                let nx = c.0 + dx[i]
                let ny = c.1 + dy[i]
                let k = ny * 100 + nx
                if nx < 0 || ny < 0 || nx >= gridSize || ny >= gridSize || blocked.contains(k) || seen.contains(k) { continue }
                seen.insert(k)
                stack.append((nx, ny))
            }
        }
        return Double(seen.count) >= Double(total) * 0.85
    }

    @discardableResult
    private func addStone(avoidHead: Bool) -> Bool {
        let mid = Double(gridSize - 1) / 2.0
        var best: Pt? = nil
        var bestScore = -1.0
        for _ in 0..<60 {
            let x = Int.random(in: 0..<gridSize)
            let y = Int.random(in: 0..<gridSize)
            if y == startRow && x <= startCol + 4 { continue }
            if isOccupied(x, y) { continue }
            if avoidHead && !snake.isEmpty && abs(snake[0].x - x) + abs(snake[0].y - y) <= 3 { continue }
            let crowd = stones.filter { abs($0.x - x) <= 2 && abs($0.y - y) <= 2 }.count
            var score = 1.0 / Double(1 + crowd) + 0.08 / (1 + hypot(Double(x) - mid, Double(y) - mid))
            if apples.contains(where: { abs($0.x - x) + abs($0.y - y) <= 2 }) { score += 0.3 }
            if !snake.isEmpty {
                let hd = snake[0]
                let ax = (x - hd.x) * dir.x + (y - hd.y) * dir.y
                let sideways = abs((x - hd.x) * dir.y) + abs((y - hd.y) * dir.x)
                if (4...9).contains(ax) && sideways <= 1 { score += 0.15 }
            }
            let nb = stones.filter { abs($0.x - x) <= 1 && abs($0.y - y) <= 1 }.count
            if nb == 1 { score += 0.25 } else if nb > 2 { score -= 0.3 }
            score *= 0.6 + Double.random(in: 0..<1) * 0.8
            if score > bestScore && stoneKeepsOpen(x, y) { bestScore = score; best = Pt(x: x, y: y) }
        }
        guard let b = best else { return false }
        stones.append(b)
        return true
    }

    private func placeStones() {
        stones.removeAll()
        if !Prestige.hasStones(st) { return }
        let want = stoneTarget()
        for _ in 0..<want { if !addStone(avoidHead: false) { break } }
    }

    private func breakStone(_ x: Int, _ y: Int) {
        guard let i = stones.firstIndex(where: { $0.x == x && $0.y == y }) else { return }
        stones.remove(at: i)
        screenShake = 6
        spawnBurst(x, y, Pal.c("#9ca3af"), 12)
        floatText(x, y, "ÇATIR! 🔨", Pal.c("#d6d3d1"), 17)
        Sfx.shared.bounce()
        let sl = lvl("stoneLoot")
        if sl > 0 {
            let base = [0, 3, 4, 5][sl]
            let v = Double(base) * Double(1 + lvl("appleValue")) * (1 + 0.10 * Double(lvl("globalBoost"))) * Prestige.mult(st) * Prestige.gardenMult(st)
            let loot = max(1, jround(v))
            st.apples += loot
            st.totalApplesCollected += loot
            st.eraApples += loot
            runApples += loot
            floatText(x, max(0, y - 1), "⛏️ +\(fmt(loot))", Pal.c("#fde047"), 15)
        }
        let gv = lvl("gemVein")
        if gv > 0 && Double.random(in: 0..<1) < [0.0, 0.15, 0.25, 0.32][gv] && !apples.contains(where: { $0.x == x && $0.y == y }) {
            let hp = appleBaseHp() * 3
            apples.append(Apple(x, y, golden: false, gem: true, hp: hp, maxHp: hp))
        }
    }

    // ---- Buz Gölü ----
    func onIce(_ x: Int, _ y: Int) -> Bool { !iceCells.isEmpty && iceCells.contains(y * 100 + x) }
    private func iceMax() -> Int { max(10, jround(Double(gridSize * gridSize) * 0.35) - 8 * lvl("thaw")) }
    private func iceTarget() -> Int { min(iceMax(), 12 + appleBaseHp() * 4) }

    @discardableResult
    private func addIcePatch(avoidHead: Bool) -> Bool {
        var best: [Int]? = nil
        var bestScore = -1.0
        for _ in 0..<24 {
            let w = 2 + Int.random(in: 0..<3)
            let hh = 2 + Int.random(in: 0..<2)
            let x0 = Int.random(in: 0..<(gridSize - w + 1))
            let y0 = Int.random(in: 0..<(gridSize - hh + 1))
            if !avoidHead && startRow >= y0 - 1 && startRow <= y0 + hh { continue }
            let cx = Double(x0) + Double(w - 1) / 2.0
            let cy = Double(y0) + Double(hh - 1) / 2.0
            if avoidHead && !snake.isEmpty && abs(Double(snake[0].x) - cx) + abs(Double(snake[0].y) - cy) < 4 { continue }
            var fresh = 0
            for x in x0..<(x0 + w) { for y in y0..<(y0 + hh) where !iceCells.contains(y * 100 + x) { fresh += 1 } }
            if fresh < 3 { continue }
            let mid = Double(gridSize - 1) / 2.0
            var score = 0.3 + 0.3 / (1 + hypot(cx - mid, cy - mid))
            let near = apples.filter { $0.x >= x0 - 1 && $0.x <= x0 + w && $0.y >= y0 - 1 && $0.y <= y0 + hh }.count
            score += min(1.5, Double(near) * 0.5)
            if !snake.isEmpty {
                let hd = snake[0]
                let ax = (cx - Double(hd.x)) * Double(dir.x) + (cy - Double(hd.y)) * Double(dir.y)
                let side = abs((cx - Double(hd.x)) * Double(dir.y)) + abs((cy - Double(hd.y)) * Double(dir.x))
                if ax >= 3 && ax <= 10 && side <= 2.5 { score += 0.8 }
            }
            score *= 0.7 + Double.random(in: 0..<1) * 0.6
            if score > bestScore { bestScore = score; best = [x0, y0, w, hh] }
        }
        guard let b = best else { return false }
        for x in b[0]..<(b[0] + b[2]) { for y in b[1]..<(b[1] + b[3]) { iceCells.insert(y * 100 + x) } }
        return true
    }

    private func placeIce() {
        iceCells.removeAll()
        if !mech("ice") { return }
        for _ in 0..<10 { if iceCells.count >= iceTarget() { break }; addIcePatch(avoidHead: false) }
    }

    // ---- Volkan ----
    private func lavaWarn() -> Int { 12 + 4 * lvl("coolBlood") }
    private func lavaMax() -> Int { jround(Double(gridSize * gridSize) * 0.14) }
    private func lavaCount() -> Int { lavaBlobs.reduce(0) { $0 + $1.cells.count } }
    private func lavaTarget() -> Int { min(lavaMax(), 6 + appleBaseHp() * 2) }

    func lavaBlobAt(_ x: Int, _ y: Int) -> Lava? {
        for b in lavaBlobs { for c in b.cells where c.0 == x && c.1 == y { return b } }
        return nil
    }

    func lavaHotAt(_ x: Int, _ y: Int) -> Bool {
        guard let b = lavaBlobAt(x, y) else { return false }
        return b.t >= b.warn
    }

    private func nearLava(_ x: Int, _ y: Int) -> Bool {
        for b in lavaBlobs {
            for c in b.cells where abs(c.0 - x) <= 1 && abs(c.1 - y) <= 1 && !(c.0 == x && c.1 == y) { return true }
        }
        return false
    }

    @discardableResult
    private func addLavaBlob(initial: Bool) -> Bool {
        var best: [(Int, Int)]? = nil
        var bestScore = -1.0
        for _ in 0..<20 {
            let w = 1 + Int.random(in: 0..<2)
            let hh = 1 + Int.random(in: 0..<2)
            let x0 = Int.random(in: 0..<(gridSize - w + 1))
            let y0 = Int.random(in: 0..<(gridSize - hh + 1))
            var cells: [(Int, Int)] = []
            for x in x0..<(x0 + w) { for y in y0..<(y0 + hh) { cells.append((x, y)) } }
            if cells.contains(where: { lavaBlobAt($0.0, $0.1) != nil || isOccupied($0.0, $0.1) }) { continue }
            if initial && startRow >= y0 - 1 && startRow <= y0 + hh { continue }
            let cx = Double(x0) + Double(w - 1) / 2.0
            let cy = Double(y0) + Double(hh - 1) / 2.0
            if !snake.isEmpty && abs(Double(snake[0].x) - cx) + abs(Double(snake[0].y) - cy) < 5 { continue }
            var score = 0.3
            let near = apples.filter { $0.x >= x0 - 1 && $0.x <= x0 + w && $0.y >= y0 - 1 && $0.y <= y0 + hh }.count
            score += min(1.5, Double(near) * 0.6)
            if !snake.isEmpty {
                let hd = snake[0]
                let ax = (cx - Double(hd.x)) * Double(dir.x) + (cy - Double(hd.y)) * Double(dir.y)
                let side = abs((cx - Double(hd.x)) * Double(dir.y)) + abs((cy - Double(hd.y)) * Double(dir.x))
                if ax >= 4 && ax <= 12 && side <= 2 { score += 0.7 }
            }
            score *= 0.7 + Double.random(in: 0..<1) * 0.6
            if score > bestScore { bestScore = score; best = cells }
        }
        guard let b = best else { return false }
        lavaBlobs.append(Lava(cells: b, t: initial ? -Int.random(in: 0..<10) : 0, warn: lavaWarn(), hot: 16))
        return true
    }

    private func placeLava() {
        lavaBlobs.removeAll()
        if !mech("lava") { return }
        for _ in 0..<8 { if lavaCount() >= lavaTarget() { break }; addLavaBlob(initial: true) }
    }

    private func tickLava() {
        if !mech("lava") { return }
        for b in lavaBlobs { b.t += 1 }
        lavaBlobs.removeAll { $0.t >= $0.warn + $0.hot }
        if lavaCount() < lavaTarget() && tickCount % 3 == 0 { addLavaBlob(initial: false) }
    }

    // ---- Karanlık Mağara ----
    private func placeCrystals() {
        crystals.removeAll()
        if !mech("cave") { return }
        var tries = 0
        while tries < 60 && crystals.count < 4 {
            tries += 1
            let x = Int.random(in: 0..<gridSize)
            let y = Int.random(in: 0..<gridSize)
            if isOccupied(x, y) || y == startRow { continue }
            if crystals.contains(where: { abs($0.x - x) + abs($0.y - y) < 5 }) { continue }
            crystals.append(Pt(x: x, y: y))
        }
    }

    // ---- efektler ----
    private func spawnDust(_ gx: Int, _ gy: Int, _ count: Int = 5) {
        for _ in 0..<count {
            let a = CGFloat.random(in: 0..<(2 * .pi))
            let sp = 0.8 + CGFloat.random(in: 0..<1) * 1.4
            particles.append(Particle(x: CGFloat(gx) + 0.5, y: CGFloat(gy) + 0.5, vx: cos(a) * sp, vy: sin(a) * sp,
                                      r: 4 + CGFloat.random(in: 0..<1) * 5, color: Pal.CREAM, stroke: true, life: 1, decay: 2.4))
        }
    }

    private func spawnBurst(_ gx: Int, _ gy: Int, _ color: UIColor, _ count: Int = 10) {
        for _ in 0..<count {
            let a = CGFloat.random(in: 0..<(2 * .pi))
            let sp = 1.6 + CGFloat.random(in: 0..<1) * 2.8
            particles.append(Particle(x: CGFloat(gx) + 0.5, y: CGFloat(gy) + 0.5, vx: cos(a) * sp, vy: sin(a) * sp,
                                      r: 3.5 + CGFloat.random(in: 0..<1) * 4.5, color: color, stroke: true, life: 1, decay: 1.9))
        }
    }

    func floatText(_ gx: Int, _ gy: Int, _ text: String, _ color: UIColor = Pal.c("#facc15"), _ size: CGFloat = 18) {
        if floatTexts.count > 30 { floatTexts.removeFirst() }
        floatTexts.append(FloatText(x: CGFloat(gx) + 0.5, y: CGFloat(gy) + 0.2, text: text, color: color, size: size, life: 1))
    }

    // ---- tehlike / yön ----
    private func isCellDangerous(_ nx: Int, _ ny: Int) -> String? {
        let out = nx < 0 || nx >= gridSize || ny < 0 || ny >= gridSize
        if out && !canWrap() { return "wall" }
        if !stones.isEmpty {
            let sx = (nx + gridSize) % gridSize
            let sy = (ny + gridSize) % gridSize
            if stones.contains(where: { $0.x == sx && $0.y == sy }) { return "rock" }
        }
        if !lavaBlobs.isEmpty && lavaHotAt((nx + gridSize) % gridSize, (ny + gridSize) % gridSize) { return "lava" }
        if ghostSteps <= 0 && !canGhost() {
            let wx = (nx + gridSize) % gridSize
            let wy = (ny + gridSize) % gridSize
            for i in 0..<(snake.count - 1) where snake[i].x == wx && snake[i].y == wy { return "self" }
        }
        return nil
    }

    private func findSafeUnlockedDir(_ head: Pt) -> Dir? {
        let cands = [Dir(x: 0, y: -1), Dir(x: 0, y: 1), Dir(x: -1, y: 0), Dir(x: 1, y: 0)].filter {
            isDirUnlocked($0.x, $0.y) && !($0.x == -dir.x && $0.y == -dir.y) && !($0.x == dir.x && $0.y == dir.y)
        }
        var best: Dir? = nil
        var bestOpen = -1
        for c in cands {
            let nx = head.x + c.x
            let ny = head.y + c.y
            if isCellDangerous(nx, ny) == nil {
                let open = isCellDangerous(nx + c.x, ny + c.y) != nil ? 1 : 2
                if open > bestOpen { bestOpen = open; best = c }
            }
        }
        return best
    }

    // ---- hasar sistemi ----
    private func magnetDamage() -> Int {
        let base = 1 + lvl("sharpTeeth")
        let pcts: [Double] = [0.0, 0.10, 0.25, 0.50]
        let ml = lvl("magnet")
        let pct = ml < pcts.count ? pcts[ml] : 0.10
        let extra = lvl("magnetPower") + (lvl("magnetPower") > 0 ? st.lvlP("voltP") : 0)
        return max(1, Int(ceil(Double(base) * pct - 1e-9))) + extra
    }

    private func applyMagnet() {
        let radius = magnetRadius()
        if radius <= 0 || snake.isEmpty { return }
        let head = snake[0]
        let gm = lvl("goldenMagnet")
        for a in Array(apples) {
            if a.dead { continue }
            let r = radius * ((gm > 0 && (a.isGolden || a.isGem)) ? 1 + CGFloat(gm) * 0.5 : 1)
            if hypot(Double(head.x - a.x), Double(head.y - a.y)) <= Double(r) { hitApple(a, magnetDamage(), "magnet", false) }
        }
    }

    private func biteDamage() -> (d: Int, crit: Bool) {
        var d = 1 + lvl("sharpTeeth") + st.lvlP("fang")
        var crit = false
        let p = lvl("critBite") > 0 ? Double(lvl("critBite")) * 0.04 + 0.02 * Double(st.lvlP("critP")) : 0.0
        if Double.random(in: 0..<1) < luck(p) { d *= 3; crit = true }
        return (d, crit)
    }

    private func killApple(_ a: Apple, _ src: String) {
        if a.dead { return }
        a.dead = true
        apples.removeAll { $0 === a }
        onEatApple(a, src)
    }

    @discardableResult
    private func hitApple(_ a: Apple, _ dmg0: Int, _ src: String, _ crit: Bool) -> Bool {
        if a.dead { return false }
        var dmg = dmg0
        let ex = lvl("executioner")
        if ex > 0 && a.hp - dmg > 0 && Double(a.hp - dmg) / Double(a.maxHp) <= Double(ex) * 0.05 { dmg = a.hp }
        a.hp -= dmg
        a.hitFlash = 1
        if a.hp <= 0 { killApple(a, src); return true }
        if src == "bite" {
            let v = lvl("venom")
            if v > 0 { a.poison = 2 + v * 2 }
        }
        if src == "bite" || src == "lightning" || src == "shock" || src == "blast" {
            if crit { floatText(a.x, a.y, "💥", Pal.c("#fb923c"), 19) } // hasar sayısı gösterilmez
            Sfx.shared.hit()
        }
        return false
    }

    private func addBolt(_ x1: Int, _ y1: Int, _ x2: Int, _ y2: Int) {
        var pts: [CGPoint] = [CGPoint(x: CGFloat(x1) + 0.5, y: CGFloat(y1) + 0.5)]
        let seg = 5
        for i in 1..<seg {
            let t = CGFloat(i) / CGFloat(seg)
            pts.append(CGPoint(
                x: CGFloat(x1) + 0.5 + CGFloat(x2 - x1) * t + (CGFloat.random(in: 0..<1) - 0.5) * 0.6,
                y: CGFloat(y1) + 0.5 + CGFloat(y2 - y1) * t + (CGFloat.random(in: 0..<1) - 0.5) * 0.6))
        }
        pts.append(CGPoint(x: CGFloat(x2) + 0.5, y: CGFloat(y2) + 0.5))
        bolts.append(Bolt(pts: pts, life: 1))
        if bolts.count > 30 { bolts.removeFirst() }
    }

    private func strikeLightning(_ count: Int) {
        let l = lvl("lightning")
        if l <= 0 { return }
        let dmg = 1 + l
        let chain = lvl("chainLightning")
        for _ in 0..<count {
            if apples.isEmpty { break }
            let target = apples[Int.random(in: 0..<apples.count)]
            let sx = target.x
            let sy = target.y
            addBolt(sx, -1, sx, sy)
            hitApple(target, dmg, "lightning", false)
            if chain > 0 {
                var lx = sx
                var ly = sy
                var used: [Apple] = [target]
                for _ in 0..<chain {
                    var best: Apple? = nil
                    var bd = 1e9
                    for a in apples {
                        if a.dead || used.contains(where: { $0 === a }) { continue }
                        let d = hypot(Double(a.x - lx), Double(a.y - ly))
                        if d < bd && d <= 5 { bd = d; best = a }
                    }
                    guard let b = best else { break }
                    used.append(b)
                    let bx = b.x
                    let by = b.y
                    addBolt(lx, ly, bx, by)
                    hitApple(b, max(1, Int(ceil(Double(dmg) * 0.6))), "lightning", false)
                    lx = bx; ly = by
                }
            }
        }
        screenShake = max(screenShake, 3)
        Sfx.shared.zap()
    }

    // ---- ana adım ----
    private func gameTick() {
        if mode != .playing { return }

        tickCount += 1
        if slowTicks > 0 { slowTicks -= 1 }
        if trimPending > 0 {
            let target = max(4, snake.count - trimPending)
            while snake.count > target { snake.removeLast() }
            trimPending = 0
        }
        prevSnake = snake
        if ghostSteps > 0 { ghostSteps -= 1 }

        if !inputQueue.isEmpty {
            var next = inputQueue.removeFirst()
            if onIce(snake[0].x, snake[0].y) && (next.x != dir.x || next.y != dir.y) &&
                isDirUnlocked(next.x, next.y) && !(next.x == -dir.x && next.y == -dir.y) {
                if skatesLeft > 0 {
                    skatesLeft -= 1
                    floatText(snake[0].x, snake[0].y, "⛸️ PATEN!", Pal.c("#bae6fd"), 16)
                } else if slipCool <= 0 && Double.random(in: 0..<1) < 0.3 {
                    // Buzda kayma: dönerken %30 kayarsın (art arda kaymaz)
                    slipCool = 6
                    let hd = snake[0]
                    let nxt = next
                    let cands = [Dir(x: dir.x, y: dir.y), Dir(x: -dir.y, y: dir.x), Dir(x: dir.y, y: -dir.x)]
                        .filter { isDirUnlocked($0.x, $0.y) && !($0.x == nxt.x && $0.y == nxt.y) }
                    let safe = cands.filter { isCellDangerous(hd.x + $0.x, hd.y + $0.y) == nil }
                    let unsafe = cands.filter { isCellDangerous(hd.x + $0.x, hd.y + $0.y) != nil }
                    var pool = Double.random(in: 0..<1) < 0.6 ? safe : unsafe
                    if pool.isEmpty { pool = safe.isEmpty ? unsafe : safe }
                    if !pool.isEmpty {
                        next = pool[Int.random(in: 0..<pool.count)]
                        floatText(hd.x, hd.y, "KAYDI! 🧊", Pal.c("#bae6fd"), 15)
                    }
                }
            }
            if isDirUnlocked(next.x, next.y) && !(next.x == -dir.x && next.y == -dir.y) {
                if next.x != dir.x || next.y != dir.y {
                    dir = next
                    spawnDust(snake[0].x, snake[0].y, 5)
                    Sfx.shared.turn()
                }
            }
        }

        let head = snake[0]
        var nx = head.x + dir.x
        var ny = head.y + dir.y
        var danger = isCellDangerous(nx, ny)

        // Taş Çekici: taşı kır ve geç
        if danger == "rock" && hammerLeft > 0 {
            hammerLeft -= 1
            breakStone((nx + gridSize) % gridSize, (ny + gridSize) % gridSize)
            danger = nil
        }

        // Isı Kalkanı: kızgın lavdan geç
        if danger == "lava" && heatLeft > 0 {
            heatLeft -= 1
            danger = nil
            screenShake = 5
            spawnBurst(head.x, head.y, Pal.c("#fb923c"), 12)
            floatText(head.x, head.y, "🔥 KALKAN!", Pal.c("#fdba74"), 17)
            Sfx.shared.bounce()
        }

        // Duvar Yastığı (çite / taşa çarpınca)
        if (danger == "wall" || danger == "rock") && canCushion() {
            if let safe = findSafeUnlockedDir(head) {
                cushionsLeft -= 1
                dir = safe
                nx = head.x + dir.x
                ny = head.y + dir.y
                danger = nil
                screenShake = 5
                spawnBurst(head.x, head.y, Pal.c("#60a5fa"), 10)
                floatText(head.x, head.y, "BOİNG! 🛡️", Pal.c("#60a5fa"), 17)
                Sfx.shared.bounce()
                let sc = lvl("shockCushion")
                if sc > 0 {
                    for a in Array(apples) { hitApple(a, sc * 2, "shock", false) }
                    floatText(head.x, max(0, head.y - 1), "🔔 ŞOK!", Pal.c("#fbbf24"), 16)
                }
            }
        }

        // Anka Kuşu
        if danger != nil && phoenixLeft > 0 {
            phoenixLeft -= 1
            ghostSteps = 6
            danger = nil
            screenShake = 6
            spawnBurst(head.x, head.y, Pal.c("#fb923c"), 14)
            floatText(head.x, head.y, "🔥 ANKA KUŞU!", Pal.c("#fb923c"), 18)
            Sfx.shared.bounce()
        }

        if danger != nil {
            triggerBonk(head.x, head.y)
            return
        }

        // Hak tüketimi: portal ve hayalet kuyruk
        if nx < 0 || nx >= gridSize || ny < 0 || ny >= gridSize {
            if canWrap() {
                wrapsLeft -= 1
                if wrapsLeft <= 0 { bgDirty = true }
                floatText(head.x, head.y, "🌀 PORTAL!", Pal.c("#60a5fa"), 16)
                Sfx.shared.pop()
                let pl = lvl("portalLoot")
                if pl > 0 {
                    let v = Double(pl) * 2.0 * Double(1 + lvl("appleValue")) * (1 + 0.10 * Double(lvl("globalBoost"))) * Prestige.mult(st)
                    let loot = max(1, jround(v))
                    st.apples += loot
                    st.totalApplesCollected += loot
                    st.eraApples += loot
                    runApples += loot
                    floatText(head.x, max(0, head.y - 1), "💰 +\(fmt(loot))", Pal.c("#fde047"), 15)
                }
            }
        }
        if ghostSteps <= 0 {
            let gx = (nx + gridSize) % gridSize
            let gy = (ny + gridSize) % gridSize
            var hit = false
            for i in 0..<(snake.count - 1) where snake[i].x == gx && snake[i].y == gy { hit = true; break }
            if hit {
                ghostLeft -= 1
                ghostSteps = 4
                floatText(head.x, head.y, "👻 HAYALET!", Pal.c("#c4b5fd"), 16)
                Sfx.shared.pop()
            }
        }

        let finalX = (nx + gridSize) % gridSize
        let finalY = (ny + gridSize) % gridSize

        snake.insert(Pt(x: finalX, y: finalY), at: 0)
        if growPending > 0 {
            growPending -= 1
            prevSnake.append(prevSnake[prevSnake.count - 1])
        } else {
            snake.removeLast()
        }

        // Isırık
        for a in Array(apples) where !a.dead && a.x == finalX && a.y == finalY {
            let b = biteDamage()
            hitApple(a, b.d, "bite", b.crit)
        }

        // Gövde Isırığı
        let bb = lvl("bodyBite")
        if bb > 0 && !apples.isEmpty {
            let segs = Array(snake.dropFirst().prefix(bb * 2))
            let bodyDmg = 1 + lvl("sharpTeeth") / 2
            for a in Array(apples) {
                if a.dead { continue }
                if segs.contains(where: { $0.x == a.x && $0.y == a.y }) { hitApple(a, bodyDmg, "body", false) }
            }
        }

        applyMagnet()

        // Bölüm mekanikleri: buz yayılır, lav döner, taşlar geri gelir
        if mech("ice") && iceCells.count < iceTarget() && tickCount % 3 == 0 { addIcePatch(avoidHead: true) }
        if slipCool > 0 { slipCool -= 1 }
        tickLava()
        if echoTimer > 0 { echoTimer -= 1 }
        if Prestige.hasStones(st) && stones.count < stoneTarget() && tickCount % 4 == 0 { addStone(avoidHead: true) }

        // Zehir
        if lvl("venom") > 0 {
            for a in Array(apples) where !a.dead && a.poison > 0 {
                a.poison -= 1
                hitApple(a, 1, "poison", false)
            }
        }

        // Yıldırım
        let lgt = lvl("lightning")
        if lgt > 0 {
            lightningTimer += 1
            let interval = jround(Double([0, 60, 56, 52, 45, 40][lgt]) * (1.0 - 0.08 * Double(st.lvlP("stormP"))))
            if lightningTimer >= interval {
                lightningTimer = 0
                strikeLightning(1)
            }
        }

        // Fidan
        let orc = lvl("orchard")
        if orc > 0 {
            orchardTimer += 1
            let interval = jround(Double([0, 100, 90, 80][orc]) * (1.0 - 0.1 * Double(st.lvlP("orchardP"))))
            if orchardTimer >= interval {
                orchardTimer = 0
                if apples.count < maxApplesOnBoard() + 8 { spawnSmartApple() }
            }
        }

        if lvl("down") > 0 || lvl("up") > 0 { maintainApples() }
    }

    private func regenRight(_ kind: String, _ x: Int, _ y: Int) {
        if kind == "cushion" {
            if cushionsLeft >= guardMax { return }
            cushionsLeft += 1
        } else {
            if wrapsLeft >= guardMax { return }
            if wrapsLeft <= 0 { bgDirty = true }
            wrapsLeft += 1
        }
        floatText(x, y, kind == "cushion" ? "🛡️ +1" : "🌀 +1", Pal.c("#93c5fd"), 16)
    }

    private func onEatApple(_ apple: Apple, _ src: String) {
        runEatenCount += 1
        eatSquashTimer = 1

        var v = Double(1 + lvl("appleValue"))
        if apple.isGolden { v *= 5 + Double(lvl("goldenValue")) * 1.5 + 0.5 * Double(st.lvlP("goldAge")) }
        if apple.isGem { v *= 20 }
        let tasteP = lvl("doubleTaste") > 0 ? Double(lvl("doubleTaste")) * 0.02 + 0.01 * Double(st.lvlP("tasteP")) : 0.0
        if Double.random(in: 0..<1) < luck(tasteP) { v *= 2 }
        let comboLvl = lvl("comboChain")
        if comboLvl > 0 {
            combo = (tickCount - lastEatTick <= 8 + lvl("comboSaver") * 4) ? combo + 1 : 1
            lastEatTick = tickCount
            if combo >= 3 { v += Double(comboLvl * (combo / 3)) }
        }
        if ghostSteps > 0 && lvl("ghostFeast") > 0 { v *= 1 + 0.15 * Double(lvl("ghostFeast")) }
        if mech("lava") && nearLava(apple.x, apple.y) {
            v *= 1.4 + 0.2 * Double(lvl("riskTaker"))
            floatText(apple.x, max(0, apple.y - 1), "🌋 RİSK!", Pal.c("#fb923c"), 15)
        }
        let lb = lvl("longBody")
        if lb > 0 { v *= 1 + Double(min(snake.count, 60)) * 0.005 * Double(lb) }
        if src == "lightning" { v *= 1 + [0.0, 0.10, 0.12, 0.15][lvl("lightningBounty")] }
        if goldRushLeft > 0 { v *= 2; goldRushLeft -= 1 }
        if apple.isGolden && lvl("goldRush") > 0 { goldRushLeft = 1 + lvl("goldRush") * 2 }
        if lvl("speedGear") > 0 && st.speedMode == "turbo" { v *= 1 + [0.0, 0.05, 0.1, 0.3][lvl("speedGear")] }
        v *= 1 + 0.10 * Double(lvl("globalBoost"))
        v *= Prestige.mult(st) * Prestige.gardenMult(st)
        let hm = lvl("harvestMoon")
        var moon = 0.0
        if hm > 0 && runEatenCount % 25 == 0 {
            moon = v * [0.0, 2.0, 3.0, 4.0][hm]
            floatText(apple.x, max(0, apple.y - 1), "🌕 HASAT AYI!", Pal.c("#fde68a"), 17)
        }
        let value = max(1, jround(v + moon))

        st.apples += value
        st.totalApplesCollected += value
        st.eraApples += value
        runApples += value

        let regenP = 6 * st.lvlP("regenP")
        let cr = lvl("cushionRegen")
        if cr > 0 && lvl("wallCushion") > 0 && runEatenCount % max(8, 58 - cr * 5 - regenP) == 0 {
            regenRight("cushion", snake[0].x, snake[0].y)
        }
        let hr = lvl("hammerRegen")
        if hr > 0 && lvl("hammer") > 0 && Prestige.hasStones(st) && runEatenCount % max(8, 70 - hr * 7 - regenP) == 0 {
            if hammerLeft < guardMax {
                hammerLeft += 1
                floatText(snake[0].x, max(0, snake[0].y - 1), "🔨 +1", Pal.c("#d6d3d1"), 15)
            }
            if mech("lava") && lvl("heatShield") > 0 && heatLeft < guardMax {
                heatLeft += 1
                floatText(snake[0].x, max(0, snake[0].y - 2), "🛡️ +1", Pal.c("#fdba74"), 15)
            }
            if mech("ice") && lvl("skates") > 0 && skatesLeft < guardMax {
                skatesLeft += 1
                floatText(snake[0].x, max(0, snake[0].y - 2), "⛸️ +1", Pal.c("#bae6fd"), 15)
            }
        }
        let pr = lvl("portalRegen")
        if pr > 0 && lvl("wallWrap") > 0 && runEatenCount % max(8, 80 - pr * 7 - regenP) == 0 {
            regenRight("wrap", snake[0].x, snake[0].y)
        }
        slowTicks = [0, 2, 3, 4][lvl("slowMo")]
        if apple.isGolden && lvl("tailTrim") > 0 { trimPending += lvl("tailTrim") }
        if lvl("echo") > 0 && mech("cave") { echoTimer = 12 }

        let tailDivisor = 1 + lvl("shortTail")
        if runEatenCount % tailDivisor == 0 { growPending += 1 }

        let special = apple.isGolden || apple.isGem
        spawnBurst(apple.x, apple.y,
                   apple.isGem ? Pal.c("#22d3ee") : (apple.isGolden ? Pal.c("#facc15") : Pal.c("#ef4444")),
                   special ? 16 : 10)
        floatText(apple.x, apple.y, "+\(fmt(value)) 🍎",
                  apple.isGem ? Pal.c("#67e8f9") : (apple.isGolden ? Pal.c("#fde047") : Pal.c("#ffffff")),
                  special ? 20 : 17)
        Sfx.shared.eat(golden: special)

        let exl = lvl("explosive")
        if exl > 0 {
            var any = false
            for o in Array(apples) {
                if o.dead { continue }
                if hypot(Double(o.x - apple.x), Double(o.y - apple.y)) <= 1.5 {
                    any = true
                    hitApple(o, exl + st.lvlP("blastP"), "blast", false)
                }
            }
            if any { spawnBurst(apple.x, apple.y, Pal.c("#fb923c"), 8); Sfx.shared.boom() }
        }

        let spl = lvl("splitApple")
        if spl > 0 && Double.random(in: 0..<1) < luck([0.0, 0.02, 0.03, 0.04][spl] + 0.01 * Double(st.lvlP("splitP"))) {
            spawnSmartApple()
            spawnSmartApple()
            floatText(apple.x, max(0, apple.y - 1), "🧬 ÇOĞALDI!", Pal.c("#86efac"), 15)
        }

        let stc = lvl("stormCharge")
        if stc > 0 && apple.isGolden && src != "lightning" { strikeLightning(stc) }

        let rainLvl = lvl("appleRain")
        if rainLvl > 0 && runEatenCount % 8 == 0 {
            for _ in 0..<(rainLvl * 2 + st.lvlP("rainP")) { spawnSmartApple() }
            floatText(snake[0].x, snake[0].y, "🌧️ ELMA YAĞMURU!", Pal.c("#38bdf8"), 18)
            Sfx.shared.rain()
        }

        host?.save()
    }

    private func triggerBonk(_ hx: Int, _ hy: Int) {
        mode = .bonked
        if runEatenCount >= 5 { interestOwed = true }
        bonkTimer = 0.85
        bonkWord = Bool.random() ? "KÜT!" : "BOİNG!"
        bonkX = hx
        bonkY = hy
        var bonus = 0
        let consLvl = lvl("consolation")
        if consLvl > 0 && runApples > 0 {
            bonus = Int(ceil(Double(runApples) * 0.08 * Double(consLvl)))
            st.apples += bonus
        }
        if runApples > bestHere() {
            st.bestBy[st.mapKey()] = runApples
            st.bestRun = max(st.bestRun, runApples)
            newRecord = true
        }
        lastRunMsg = runApples > 0
            ? "Son tur: +\(fmt(runApples)) 🍎\(bonus > 0 ? " (+\(fmt(bonus)) ödül)" : "")"
            : "Çite çarptın! Tekrar dene!"
        recordMsg = newRecord ? "🏆 YENİ REKOR!" : ""
        screenShake = 11
        spawnBurst(hx, hy, Pal.c("#facc15"), 14)
        spawnBurst(hx, hy, Pal.c("#ef4444"), 10)
        Sfx.shared.bonk()
        host?.save()
    }

    // ---- girdi ----
    func resumePlay(_ now: Int) {
        if mode != .ready && mode != .paused { return }
        if now < inputLockUntil { return }
        dismissSpeedTip()
        mode = .playing
        tickAccum = 0
    }

    func togglePause(_ now: Int) {
        if mode == .playing { mode = .paused } else { resumePlay(now) }
    }

    func autoPause() {
        if mode == .playing { mode = .paused }
    }

    /// "ok" | "rev" | "locked" | "ignored"
    func queueDirection(_ dx: Int, _ dy: Int, _ now: Int) -> String {
        let waiting = mode == .ready || mode == .paused
        if mode != .playing && !waiting { return "ignored" }
        if waiting && now < inputLockUntil { return "ignored" }
        if !isDirUnlocked(dx, dy) {
            if now - lastLockedMsg > 3000 {
                lastLockedMsg = now
                Sfx.shared.nope()
                host?.toast("🔒 Bu yön henüz kilitli! Yetenek Ağacından aç!")
            }
            return "locked"
        }
        if waiting { resumePlay(now) }
        lastManualTick = tickCount
        let last = inputQueue.last ?? dir
        if dx == -last.x && dy == -last.y { return "rev" }
        if dx == last.x && dy == last.y { return "ok" }
        if inputQueue.count < 2 { inputQueue.append(Dir(x: dx, y: dy)) } else { inputQueue[1] = Dir(x: dx, y: dy) }
        return "ok"
    }

    // ---- yetenek satın alma ----
    func buyOnce(_ id: String) -> Bool {
        guard let s = Tree.MAP[id] else { return false }
        if !isVisible(s) { return false }
        let l = lvl(id)
        if l >= s.maxLevel { return false }
        let c = cost(s)
        if st.apples < c { return false }
        st.apples -= c
        st.skills[id] = l + 1
        return true
    }

    // ---- kare güncellemesi ----
    func interp() -> CGFloat {
        if mode != .playing { return 1 }
        let ti = 1 / tickRate()
        return min(1, tickAccum / ti)
    }

    func update(_ dt: CGFloat, _ now: Int) {
        if mode == .tree { return }

        if mode == .playing {
            let tickInterval = 1 / tickRate()
            tickAccum += dt
            var safety = 0
            while tickAccum >= tickInterval && safety < 3 {
                gameTick()
                tickAccum -= tickInterval
                safety += 1
                if mode != .playing { break }
            }
            if safety >= 3 { tickAccum = 0 }
        } else if mode == .bonked {
            bonkTimer -= dt
            if bonkTimer <= 0 {
                if !st.treeIntroSeen {
                    st.treeIntroSeen = true
                    host?.save()
                    host?.openTree(fromDeath: true)
                } else {
                    startRun()
                    inputLockUntil = now + 900
                }
            }
        }

        if eatSquashTimer > 0 { eatSquashTimer = max(0, eatSquashTimer - dt * 4.5) }
        if screenShake > 0 { screenShake = max(0, screenShake - dt * 28) }

        let magR = magnetRadius()
        let gmL = lvl("goldenMagnet")
        let mHead: Pt? = (magR > 0 && mode == .playing && !snake.isEmpty) ? snake[0] : nil
        for a in apples {
            let rr = magR * ((gmL > 0 && (a.isGolden || a.isGem)) ? 1 + CGFloat(gmL) * 0.5 : 1)
            var inField = false
            if let h = mHead { inField = hypot(Double(h.x - a.x), Double(h.y - a.y)) <= Double(rr) }
            a.pull += ((inField ? 1 : 0) - a.pull) * min(1, dt * 12)
            if a.popScale < 1 { a.popScale = min(1, a.popScale + dt * 5.5) }
            if a.hitFlash > 0 { a.hitFlash = max(0, a.hitFlash - dt * 5) }
        }
        for i in bolts.indices { bolts[i].life -= dt * 4 }
        bolts.removeAll { $0.life <= 0 }
        for i in particles.indices {
            particles[i].x += particles[i].vx * dt
            particles[i].y += particles[i].vy * dt
            particles[i].vx *= 0.92
            particles[i].vy *= 0.92
            particles[i].life -= particles[i].decay * dt
        }
        particles.removeAll { $0.life <= 0 }
        while particles.count > 160 { particles.removeFirst() }
        for i in floatTexts.indices {
            floatTexts[i].y -= dt * 1.4
            floatTexts[i].life -= dt * 1.25
        }
        floatTexts.removeAll { $0.life <= 0 }
    }
}
