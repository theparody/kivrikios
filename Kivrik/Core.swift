import UIKit

// MARK: - Renk yardımcıları

enum Pal {
    private static var cache: [String: UIColor] = [:]

    /// "#rgb" / "#rrggbb" / "#aarrggbb"
    static func c(_ s: String) -> UIColor {
        if let v = cache[s] { return v }
        var h = s.trimmingCharacters(in: .whitespaces)
        if h.hasPrefix("#") { h.removeFirst() }
        if h.count == 3 { h = h.map { "\($0)\($0)" }.joined() }
        var v: UInt64 = 0
        Scanner(string: h).scanHexInt64(&v)
        let col: UIColor
        if h.count == 8 {
            col = UIColor(red: CGFloat((v >> 16) & 0xff) / 255, green: CGFloat((v >> 8) & 0xff) / 255,
                          blue: CGFloat(v & 0xff) / 255, alpha: CGFloat((v >> 24) & 0xff) / 255)
        } else {
            col = UIColor(red: CGFloat((v >> 16) & 0xff) / 255, green: CGFloat((v >> 8) & 0xff) / 255,
                          blue: CGFloat(v & 0xff) / 255, alpha: 1)
        }
        cache[s] = col
        return col
    }

    static func a(_ color: UIColor, _ alpha: CGFloat) -> UIColor {
        color.withAlphaComponent(max(0, min(1, alpha)))
    }

    static let INK = c("#231f20")
    static let CREAM = c("#fff8e7")
}

/// Kotlin'in Math.round(double) davranışı (yarım yukarı yuvarlar).
@inline(__always) func jround(_ x: Double) -> Int { Int((x + 0.5).rounded(.down)) }

// MARK: - Yetenek ağacı

struct Skill {
    let id: String
    let name: String
    let branch: String
    let icon: String
    let parent: String?
    let costs: [Int]
    let desc: String
    let x: CGFloat
    let y: CGFloat

    var maxLevel: Int { costs.count }

    /// Düğümde gösterilen kısa ad (parantez içi kaldırılır).
    var shortName: String {
        name.replacingOccurrences(of: "\\s*\\(.*\\)", with: "", options: .regularExpression)
    }
}

enum Tree {
    static let BR_G = "Taş Dalı • Taş Bahçe (Yeniden Ekimden sonra)"
    static let BR_H = "Buz Dalı • Buz Gölü (Yeniden Ekimden sonra)"
    static let BR_I = "Lav Dalı • Volkan (Yeniden Ekimden sonra)"
    static let BR_J = "Mağara Dalı • Karanlık Mağara (Yeniden Ekimden sonra)"

    static let ALL: [Skill] = allSkills
    static let MAP: [String: Skill] = Dictionary(uniqueKeysWithValues: allSkills.map { ($0.id, $0) })
    static let worldW: CGFloat = 2256
    static let worldH: CGFloat = 1260
}

// MARK: - Kalıcı oyun durumu

final class GameState {
    var apples = 0
    var totalApplesCollected = 0
    var runs = 0
    var bestRun = 0
    var skills: [String: Int] = [:]
    var speedMode = "normal" // slow | normal | turbo
    var soundEnabled = true
    var treeIntroSeen = false
    var hapticsEnabled = true
    var swipeUsed = false
    var speedTipDone = false
    var btnSize = 0   // 0 küçük, 1 normal, 2 büyük
    var swipeSens = 1 // 0 yavaş, 1 normal, 2 hızlı

    // prestij
    var seeds = 0
    var seedsEarned = 0
    var eraApples = 0
    var prestiges = 0
    var gardenTier = 0 // 0 Çayır, 1 Taş, 2 Buz, 3 Volkan, 4 Mağara
    var prestigeSeen = false
    var shopPending = false
    var pskills: [String: Int] = [:]
    var bestBy: [String: Int] = [:]

    // Mağara sonrası: karışık haritalar
    var chaos = false
    var chaosIntro = false
    var finished = false
    var mixTheme = "ice"
    var mixMech: [String] = ["lava"]

    init() {
        for s in Tree.ALL { skills[s.id] = (s.id == "right") ? 1 : 0 }
    }

    func mech(_ m: String) -> Bool { chaos ? mixMech.contains(m) : garden() == m }
    /// Görsel tema (zemin renkleri, çit).
    func theme() -> String { chaos ? mixTheme : garden() }
    func mapKey() -> String { chaos ? "chaos" : garden() }

    func lvl(_ id: String) -> Int { skills[id] ?? 0 }
    func lvlP(_ id: String) -> Int { pskills[id] ?? 0 }

    func garden() -> String {
        if gardenTier >= 4 { return "cave" }
        if gardenTier >= 3 { return "lava" }
        if gardenTier >= 2 { return "ice" }
        if gardenTier >= 1 { return "stone" }
        return "meadow"
    }
}

enum Store {
    private static let key = "kivrik_yilan_ios_v1.save"

    static func load() -> GameState {
        let st = GameState()
        guard let raw = UserDefaults.standard.string(forKey: key),
              let data = raw.data(using: .utf8),
              let o = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else { return st }

        func int(_ k: String, _ d: Int = 0) -> Int { (o[k] as? NSNumber)?.intValue ?? d }
        func bool(_ k: String, _ d: Bool = false) -> Bool { (o[k] as? NSNumber)?.boolValue ?? d }
        func str(_ k: String, _ d: String = "") -> String { (o[k] as? String) ?? d }

        st.apples = max(0, int("apples"))
        st.totalApplesCollected = max(0, int("totalApplesCollected"))
        st.runs = max(0, int("runs"))
        st.bestRun = max(0, int("bestRun"))
        let sk = o["skills"] as? [String: Any]
        for s in Tree.ALL {
            let v = (sk?[s.id] as? NSNumber)?.intValue ?? 0
            st.skills[s.id] = min(max(v, 0), s.maxLevel)
        }
        st.skills["right"] = 1
        let sm = str("speedMode", "normal")
        st.speedMode = (sm == "slow" || sm == "normal" || sm == "turbo") ? sm : "normal"
        st.soundEnabled = bool("soundEnabled", true)
        st.hapticsEnabled = bool("hapticsEnabled", true)
        st.swipeUsed = bool("swipeUsed")
        st.speedTipDone = bool("speedTipDone")
        st.btnSize = min(max(int("btnSize", 0), 0), 2)
        st.swipeSens = min(max(int("swipeSens", 1), 0), 2)
        st.treeIntroSeen = o["treeIntroSeen"] != nil ? bool("treeIntroSeen") : (st.runs > 1 || st.bestRun > 0)
        st.seeds = max(0, int("seeds"))
        st.seedsEarned = max(0, int("seedsEarned"))
        st.eraApples = max(0, int("eraApples"))
        st.prestiges = max(0, int("prestiges"))
        st.gardenTier = min(max(int("gardenTier", 0), 0), 4)
        st.prestigeSeen = bool("prestigeSeen")
        st.shopPending = bool("shopPending")
        let ps = o["pskills"] as? [String: Any]
        for u in Prestige.ALL {
            let v = (ps?[u.id] as? NSNumber)?.intValue ?? 0
            st.pskills[u.id] = min(max(v, 0), u.costs.count)
        }
        st.chaos = bool("chaos") && st.gardenTier >= 4
        st.chaosIntro = bool("chaosIntro") && st.chaos
        st.finished = bool("finished")
        if st.chaos {
            let th = str("mixTheme")
            let mm = str("mixMech").split(separator: ",").map(String.init).filter { $0 == "ice" || $0 == "lava" || $0 == "cave" }
            if Prestige.CHAOS_THEMES.contains(th) && !mm.isEmpty { st.mixTheme = th; st.mixMech = mm } else { Prestige.rollMix(st) }
        }
        if let bb = o["bestBy"] as? [String: Any] {
            for g in ["meadow", "stone", "ice", "lava", "cave", "chaos"] {
                st.bestBy[g] = max(0, (bb[g] as? NSNumber)?.intValue ?? 0)
            }
        } else {
            st.bestBy[st.garden()] = st.bestRun
        }
        return st
    }

    static func save(_ st: GameState) {
        var o: [String: Any] = [:]
        o["apples"] = st.apples
        o["totalApplesCollected"] = st.totalApplesCollected
        o["runs"] = st.runs
        o["bestRun"] = st.bestRun
        o["skills"] = st.skills
        o["speedMode"] = st.speedMode
        o["soundEnabled"] = st.soundEnabled
        o["hapticsEnabled"] = st.hapticsEnabled
        o["swipeUsed"] = st.swipeUsed
        o["speedTipDone"] = st.speedTipDone
        o["btnSize"] = st.btnSize
        o["swipeSens"] = st.swipeSens
        o["treeIntroSeen"] = st.treeIntroSeen
        o["seeds"] = st.seeds
        o["seedsEarned"] = st.seedsEarned
        o["eraApples"] = st.eraApples
        o["prestiges"] = st.prestiges
        o["gardenTier"] = st.gardenTier
        o["prestigeSeen"] = st.prestigeSeen
        o["shopPending"] = st.shopPending
        o["chaos"] = st.chaos
        o["chaosIntro"] = st.chaosIntro
        o["finished"] = st.finished
        o["mixTheme"] = st.mixTheme
        o["mixMech"] = st.mixMech.joined(separator: ",")
        o["pskills"] = st.pskills
        o["bestBy"] = st.bestBy
        if let data = try? JSONSerialization.data(withJSONObject: o),
           let s = String(data: data, encoding: .utf8) {
            UserDefaults.standard.set(s, forKey: key)
        }
    }

    static func clear() {
        UserDefaults.standard.removeObject(forKey: key)
    }
}

/// 12500 -> 12.5K gibi kısa sayı biçimi.
func fmt(_ n: Int) -> String {
    let v = Double(max(0, n))
    func f(_ x: Double, _ u: String) -> String {
        var s = String(format: "%.1f", x)
        if s.hasSuffix(".0") { s.removeLast(2) }
        return s + u
    }
    if v >= 1e9 { return f(v / 1e9, "B") }
    if v >= 1e6 { return f(v / 1e6, "M") }
    if v >= 1e4 { return f(v / 1e3, "K") }
    return String(Int(v.rounded(.down)))
}

// MARK: - Prestij (Kutsal Ağaç)

struct PUp {
    let id: String
    let name: String
    let icon: String
    let costs: [Int]
    let parent: String?
    let parentMax: Bool
    let desc: String
}

enum Prestige {
    static let SEED_BASE = 300000.0
    static let NEED = 0.8 // sonraki bölüme geçmek için gereken ağaç tamamlama oranı

    static let ALL: [PUp] = allPUps
    static let MAP: [String: PUp] = Dictionary(uniqueKeysWithValues: allPUps.map { ($0.id, $0) })

    static let LEGACY: [(String, [String])] = [
        ("legacy1", ["down", "up", "left", "wallCushion"]),
        ("legacy2", ["wallWrap", "ghostTail"]),
        ("stoneHeritage", ["hammer"]),
        ("iceHeritage", ["skates"]),
        ("lavaHeritage", ["heatShield"]),
        ("caveHeritage", ["lantern"]),
    ]

    static func locked(_ st: GameState, _ u: PUp) -> Bool {
        guard let par = u.parent, let p = MAP[par] else { return false }
        return st.lvlP(par) < (u.parentMax ? p.costs.count : 1)
    }

    static func mult(_ st: GameState) -> Double {
        (1 + 0.15 * Double(st.lvlP("soil")) + 0.10 * Double(st.lvlP("soil2"))) * pow(1.01, Double(min(st.seedsEarned, 200)))
    }

    static func seedGain(_ st: GameState) -> Int {
        let luck = 1 + 0.10 * Double(st.lvlP("seedLuck")) + 0.12 * Double(st.lvlP("seedLuck2"))
        return Int((2.5 * pow(Double(st.eraApples) / SEED_BASE, 0.5) * luck).rounded(.down))
    }

    static func applyLegacy(_ st: GameState) {
        for (key, ids) in LEGACY where st.lvlP(key) > 0 {
            for id in ids where Tree.MAP[id] != nil && st.lvl(id) < 1 { st.skills[id] = 1 }
        }
    }

    // ağaç tamamlama oranları
    static func completion(_ st: GameState, excludeLava: Bool, excludeAllBranches: Bool) -> Double {
        var have = 0
        var tot = 0
        for s in Tree.ALL {
            let g = s.branch == Tree.BR_G || s.branch == Tree.BR_H
            let l = s.branch == Tree.BR_I
            let c = s.branch == Tree.BR_J
            if c { continue }
            if excludeAllBranches && (g || l) { continue }
            if !excludeAllBranches && excludeLava && l { continue }
            tot += s.maxLevel
            have += min(s.maxLevel, st.lvl(s.id))
        }
        return tot > 0 ? Double(have) / Double(tot) : 0
    }
    static func treeCompletion(_ st: GameState) -> Double { completion(st, excludeLava: true, excludeAllBranches: true) }
    static func fullCompletion(_ st: GameState, withLava: Bool) -> Double { completion(st, excludeLava: !withLava, excludeAllBranches: false) }

    static func hasStones(_ st: GameState) -> Bool { st.garden() != "meadow" }

    static func gardenMult(_ st: GameState) -> Double {
        let sb = 0.15 * Double(st.lvl("stoneBloom"))
        let ib = 0.2 * Double(st.lvl("iceBloom"))
        let mb = 0.3 * Double(st.lvl("magmaBloom"))
        let cb = 0.3 * Double(st.lvl("caveBloom"))
        switch st.garden() {
        case "stone": return 2.5 + sb
        case "ice": return 4 + sb + ib
        case "lava": return 6 + sb + ib + mb
        case "cave": return 8 + sb + ib + mb + cb
        default: return 1.0
        }
    }

    static func costInflation(_ st: GameState) -> Double { max(1.0, mult(st) * gardenMult(st)) }

    /// Ağaçta bu dal şu an görünür mü?
    static func branchOpen(_ st: GameState, _ branch: String) -> Bool {
        switch branch {
        case Tree.BR_G: return st.gardenTier >= 1
        case Tree.BR_H: return st.gardenTier >= 2
        case Tree.BR_I: return st.gardenTier >= 3
        case Tree.BR_J: return st.gardenTier >= 4
        default: return true
        }
    }

    /// "Yeniden Ek" düğmesi görünür mü?
    static func available(_ st: GameState) -> Bool {
        if st.chaos && allPMaxed(st) { return false }
        if st.gardenTier == 1 && treeCompletion(st) < NEED { return false }
        if st.gardenTier == 2 && fullCompletion(st, withLava: false) < NEED { return false }
        if st.gardenTier == 3 && fullCompletion(st, withLava: true) < NEED { return false }
        var cheapest = Int.max
        for u in ALL {
            let l = st.lvlP(u.id)
            if l < u.costs.count && !locked(st, u) { cheapest = min(cheapest, u.costs[l]) }
        }
        let gain = seedGain(st)
        if cheapest != Int.max && st.seeds + gain < cheapest { return false }
        return gain >= 1
    }

    // Karışık harita
    static let CHAOS_THEMES = ["stone", "ice", "lava", "cave"]
    private static let CHAOS_MIXES: [[String]] = [["ice"], ["lava"], ["cave"], ["ice", "lava"], ["cave", "ice"]]

    static func rollMix(_ st: GameState) {
        let prevT = st.mixTheme
        let prevM = st.mixMech
        for _ in 0..<30 {
            let theme = CHAOS_THEMES.randomElement()!
            let mech = CHAOS_MIXES.randomElement()!
            if theme == prevT && mech == prevM { continue }
            if mech.count == 1 && mech[0] == theme && Double.random(in: 0..<1) < 0.75 { continue }
            st.mixTheme = theme
            st.mixMech = mech
            return
        }
        st.mixTheme = "ice"
        st.mixMech = ["lava"]
    }

    static func mixLabel(_ st: GameState) -> String {
        let names = ["ice": "🧊 Buz", "lava": "🌋 Lav", "cave": "🕳️ Karanlık"]
        let th = ["stone": "🪨", "ice": "🧊", "lava": "🌋", "cave": "🕳️"]
        return "\(th[st.mixTheme] ?? "") görünüm · " + st.mixMech.map { names[$0] ?? $0 }.joined(separator: " + ")
    }

    static func allPMaxed(_ st: GameState) -> Bool { ALL.allSatisfy { st.lvlP($0.id) >= $0.costs.count } }
    static func treeFull(_ st: GameState) -> Bool { Tree.ALL.allSatisfy { st.lvl($0.id) >= $0.maxLevel } }
    static func finaleReady(_ st: GameState) -> Bool { st.chaos && allPMaxed(st) && treeFull(st) }

    /// Yeniden Ek: durumu günceller. Kazanılan tohumu döndürür (0 = yapılamadı).
    static func doPrestige(_ st: GameState) -> Int {
        let gain = seedGain(st)
        if gain < 1 || !available(st) { return 0 }
        st.seeds += gain
        st.seedsEarned += gain
        let wasFinalTier = st.gardenTier >= 4 // Mağara'dayken ekim = evrenin bozulması
        if wasFinalTier && !st.chaos { st.chaos = true; st.chaosIntro = true }
        if st.gardenTier == 0 { st.gardenTier = 1 }
        else if st.gardenTier == 1 && treeCompletion(st) >= NEED { st.gardenTier = 2 }
        else if st.gardenTier == 2 && fullCompletion(st, withLava: false) >= NEED { st.gardenTier = 3 }
        else if st.gardenTier == 3 && fullCompletion(st, withLava: true) >= NEED { st.gardenTier = 4 }
        if st.chaos { rollMix(st) }
        st.prestiges += 1
        st.eraApples = 0
        for s in Tree.ALL { st.skills[s.id] = (s.id == "right") ? 1 : 0 }
        applyLegacy(st)
        let g2 = st.lvlP("gift2")
        let g1 = st.lvlP("gift")
        st.apples = g2 > 0 ? [5000, 20000, 80000][g2 - 1] : [0, 150, 500, 1200][g1]
        st.shopPending = true
        return gain
    }

    static func buy(_ st: GameState, _ id: String) -> Bool {
        guard let u = MAP[id] else { return false }
        let l = st.lvlP(id)
        if l >= u.costs.count || locked(st, u) { return false }
        let c = u.costs[l]
        if st.seeds < c { return false }
        st.seeds -= c
        st.pskills[id] = l + 1
        applyLegacy(st)
        return true
    }
}
