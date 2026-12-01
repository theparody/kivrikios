import UIKit

typealias Canvas = CGContext

// MARK: - CGContext yardımcıları (Android Canvas karşılıkları)

extension CGContext {
    func save() { saveGState() }
    func restore() { restoreGState() }
    func translate(_ x: CGFloat, _ y: CGFloat) { translateBy(x: x, y: y) }
    func scale(_ sx: CGFloat, _ sy: CGFloat) { scaleBy(x: sx, y: sy) }
    /// Derece cinsinden döndürme (Android rotate).
    func rotateDeg(_ d: CGFloat) { rotate(by: d * .pi / 180) }
    /// (px, py) etrafında ölçekle.
    func scale(_ sx: CGFloat, _ sy: CGFloat, around px: CGFloat, _ py: CGFloat) {
        translateBy(x: px, y: py); scaleBy(x: sx, y: sy); translateBy(x: -px, y: -py)
    }

    /// Android saveLayerAlpha karşılığı: gövdeyi tek grup olarak verilen opaklıkla birleştirir.
    func layerAlpha(_ alpha: CGFloat, _ body: () -> Void) {
        saveGState()
        setAlpha(max(0, min(1, alpha)))
        beginTransparencyLayer(auxiliaryInfo: nil)
        body()
        endTransparencyLayer()
        restoreGState()
    }
}

// MARK: - Ink

enum TextAlign { case left, center }

final class Ink {
    private var fonts: [CGFloat: UIFont] = [:]

    func font(_ size: CGFloat) -> UIFont {
        if let f = fonts[size] { return f }
        let f = UIFont.systemFont(ofSize: size, weight: .bold)
        fonts[size] = f
        return f
    }

    // ---- ilkel şekiller ----
    func fillRect(_ c: Canvas, _ l: CGFloat, _ t: CGFloat, _ r: CGFloat, _ b: CGFloat, _ color: UIColor) {
        c.setFillColor(color.cgColor)
        c.fill(CGRect(x: l, y: t, width: r - l, height: b - t))
    }

    func strokeRect(_ c: Canvas, _ l: CGFloat, _ t: CGFloat, _ r: CGFloat, _ b: CGFloat, _ color: UIColor, _ w: CGFloat) {
        c.setStrokeColor(color.cgColor)
        c.setLineWidth(w)
        c.setLineJoin(.round)
        c.stroke(CGRect(x: l, y: t, width: r - l, height: b - t))
    }

    func fillCircle(_ c: Canvas, _ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ color: UIColor) {
        c.setFillColor(color.cgColor)
        c.fillEllipse(in: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r))
    }

    func strokeCircle(_ c: Canvas, _ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ color: UIColor, _ w: CGFloat, dash: [CGFloat]? = nil, phase: CGFloat = 0) {
        c.saveGState()
        c.setStrokeColor(color.cgColor)
        c.setLineWidth(w)
        if let d = dash { c.setLineDash(phase: phase, lengths: d) }
        c.strokeEllipse(in: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r))
        c.restoreGState()
    }

    func fillOval(_ c: Canvas, _ l: CGFloat, _ t: CGFloat, _ r: CGFloat, _ b: CGFloat, _ color: UIColor) {
        c.setFillColor(color.cgColor)
        c.fillEllipse(in: CGRect(x: l, y: t, width: r - l, height: b - t))
    }

    func strokeOval(_ c: Canvas, _ l: CGFloat, _ t: CGFloat, _ r: CGFloat, _ b: CGFloat, _ color: UIColor, _ w: CGFloat) {
        c.setStrokeColor(color.cgColor)
        c.setLineWidth(w)
        c.strokeEllipse(in: CGRect(x: l, y: t, width: r - l, height: b - t))
    }

    func line(_ c: Canvas, _ x1: CGFloat, _ y1: CGFloat, _ x2: CGFloat, _ y2: CGFloat, _ color: UIColor, _ w: CGFloat,
              round: Bool = false, dash: [CGFloat]? = nil, phase: CGFloat = 0) {
        c.saveGState()
        c.setStrokeColor(color.cgColor)
        c.setLineWidth(w)
        c.setLineCap(round ? .round : .butt)
        if let d = dash { c.setLineDash(phase: phase, lengths: d) }
        c.move(to: CGPoint(x: x1, y: y1))
        c.addLine(to: CGPoint(x: x2, y: y2))
        c.strokePath()
        c.restoreGState()
    }

    func fillPath(_ c: Canvas, _ p: CGPath, _ color: UIColor) {
        c.setFillColor(color.cgColor)
        c.addPath(p)
        c.fillPath()
    }

    func strokePath(_ c: Canvas, _ p: CGPath, _ color: UIColor, _ w: CGFloat, round: Bool = false) {
        c.saveGState()
        c.setStrokeColor(color.cgColor)
        c.setLineWidth(w)
        c.setLineJoin(.round)
        c.setLineCap(round ? .round : .butt)
        c.addPath(p)
        c.strokePath()
        c.restoreGState()
    }

    func roundedPath(_ l: CGFloat, _ t: CGFloat, _ r: CGFloat, _ b: CGFloat, _ rad: CGFloat) -> CGPath {
        let w = max(0, r - l), h = max(0, b - t)
        let rr = max(0, min(rad, min(w, h) / 2))
        return CGPath(roundedRect: CGRect(x: l, y: t, width: w, height: h), cornerWidth: rr, cornerHeight: rr, transform: nil)
    }

    // ---- çizgi roman kutuları ----
    func rrFill(_ c: Canvas, _ l: CGFloat, _ t: CGFloat, _ r: CGFloat, _ b: CGFloat, _ rad: CGFloat, _ color: UIColor) {
        fillPath(c, roundedPath(l, t, r, b, rad), color)
    }

    func rrStroke(_ c: Canvas, _ l: CGFloat, _ t: CGFloat, _ r: CGFloat, _ b: CGFloat, _ rad: CGFloat, _ color: UIColor, _ w: CGFloat) {
        strokePath(c, roundedPath(l, t, r, b, rad), color, w)
    }

    /// CSS "border-box": tüm dikdörtgen dolgulu, kenarlık içeride.
    func bordered(_ c: Canvas, _ l: CGFloat, _ t: CGFloat, _ r: CGFloat, _ b: CGFloat, _ rad: CGFloat, _ fill: UIColor, _ border: CGFloat = 3.5) {
        rrFill(c, l, t, r, b, rad, Pal.INK)
        let ir = max(0, rad - border)
        rrFill(c, l + border, t + border, r - border, b - border, ir, fill)
    }

    /// Kalın kenarlık + alttan düşen sert gölge.
    func comicBox(_ c: Canvas, _ l: CGFloat, _ t: CGFloat, _ r: CGFloat, _ b: CGFloat, _ rad: CGFloat, _ fill: UIColor,
                  _ border: CGFloat = 3.5, _ shadow: CGFloat = 5, pressed: Bool = false, alpha: CGFloat = 1) {
        let sh: CGFloat = pressed ? 1 : shadow
        let dy: CGFloat = pressed ? shadow - 1 : 0
        let body = {
            self.rrFill(c, l, t + dy + sh, r, b + dy + sh, rad, Pal.INK)
            self.bordered(c, l, t + dy, r, b + dy, rad, fill, border)
        }
        if alpha < 1 { c.layerAlpha(alpha, body) } else { body() }
    }

    // ---- yazı ----
    func measure(_ s: String, _ size: CGFloat) -> CGFloat {
        ceil((s as NSString).size(withAttributes: [.font: font(size)]).width)
    }

    /// y = satırın dikey ortası.
    func text(_ c: Canvas, _ s: String, _ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ color: UIColor,
              align: TextAlign = .center, outline: UIColor? = nil, lw: CGFloat = 0) {
        if s.isEmpty { return }
        let f = font(size)
        let w = (s as NSString).size(withAttributes: [.font: f]).width
        let left: CGFloat = align == .center ? x - w / 2 : x
        let top = y + (f.ascender + f.descender) / 2 - f.ascender
        if lw > 0 {
            c.saveGState()
            c.setLineJoin(.round)
            let attrs: [NSAttributedString.Key: Any] = [
                .font: f,
                .strokeColor: outline ?? Pal.INK,
                .strokeWidth: lw / size * 100.0,
            ]
            (s as NSString).draw(at: CGPoint(x: left, y: top), withAttributes: attrs)
            c.restoreGState()
        }
        (s as NSString).draw(at: CGPoint(x: left, y: top), withAttributes: [.font: f, .foregroundColor: color])
    }

    // ---- emoji'li ("zengin") yazı ----
    func richWidth(_ s: String, _ size: CGFloat) -> CGFloat {
        var total: CGFloat = 0
        for (part, key) in Glyphs.splitRich(s) { total += key != nil ? size * 1.15 : measure(part, size) }
        return total
    }

    /// Ortalanmış yazı; içindeki emojiler çizgi film ikonu olarak çizilir. lw > 0 ise ink konturlu.
    func rich(_ c: Canvas, _ s: String, _ cx: CGFloat, _ cy: CGFloat, _ size: CGFloat, _ color: UIColor, _ lw: CGFloat = 0) {
        let parts = Glyphs.splitRich(s)
        let iw = size * 1.15
        var total: CGFloat = 0
        for (part, key) in parts { total += key != nil ? iw : measure(part, size) }
        var x = cx - total / 2
        for (part, key) in parts {
            if let key = key {
                Glyphs.drawEmoji(c, key, x, cy - iw / 2, iw)
                x += iw
            } else if !part.isEmpty {
                text(c, part, x, cy, size, color, align: .left, outline: Pal.INK, lw: lw)
                x += measure(part, size)
            }
        }
    }

    /// Sola yaslı zengin yazı.
    func richLeft(_ c: Canvas, _ s: String, _ x: CGFloat, _ cy: CGFloat, _ size: CGFloat, _ color: UIColor) {
        rich(c, s, x + richWidth(s, size) / 2, cy, size, color, 0)
    }

    // ---- çok satırlı metin (StaticLayout karşılığı) ----
    final class TextBlock {
        let attr: NSAttributedString
        let width: CGFloat
        let height: CGFloat
        init(attr: NSAttributedString, width: CGFloat, height: CGFloat) { self.attr = attr; self.width = width; self.height = height }
        func draw(at p: CGPoint) {
            attr.draw(with: CGRect(x: p.x, y: p.y, width: width, height: height),
                      options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine], context: nil)
        }
    }

    private var blockCache: [String: TextBlock] = [:]

    func layout(_ text: String, size: CGFloat, width: CGFloat, color: UIColor, maxLines: Int, center: Bool = false) -> TextBlock {
        let key = "\(size)|\(Int(width))|\(color.hashValue)|\(maxLines)|\(center)|\(text)"
        if let b = blockCache[key] { return b }
        if blockCache.count > 80 { blockCache.removeAll() }
        let f = font(size)
        let ps = NSMutableParagraphStyle()
        ps.alignment = center ? .center : .left
        ps.lineHeightMultiple = 1.12
        ps.lineBreakMode = .byWordWrapping
        let attr = NSAttributedString(string: text, attributes: [.font: f, .foregroundColor: color, .paragraphStyle: ps])
        let w = max(10, CGFloat(Int(width)))
        let full = attr.boundingRect(with: CGSize(width: w, height: .greatestFiniteMagnitude),
                                     options: [.usesLineFragmentOrigin], context: nil)
        let lineH = f.lineHeight * 1.12
        let h = min(ceil(full.height), lineH * CGFloat(maxLines))
        let b = TextBlock(attr: attr, width: w, height: h)
        blockCache[key] = b
        return b
    }
}

// MARK: - Küçük SVG path ayrıştırıcı (M L H V C S Q A Z, mutlak + göreli)

enum SvgPath {
    static func parse(_ d: String) -> CGPath {
        let p = CGMutablePath()
        let s = Array(d.unicodeScalars)
        var i = 0
        let n = s.count
        var cmd: Character = " "
        var cx: CGFloat = 0, cy: CGFloat = 0, sx: CGFloat = 0, sy: CGFloat = 0
        var lcx: CGFloat = 0, lcy: CGFloat = 0
        var ctl = false

        func isSep(_ u: Unicode.Scalar) -> Bool { u == " " || u == "," || u == "\n" || u == "\t" || u == "\r" }
        func skipSep() { while i < n && isSep(s[i]) { i += 1 } }
        func num() -> CGFloat {
            skipSep()
            let st = i
            if i < n && (s[i] == "-" || s[i] == "+") { i += 1 }
            var dot = false
            while i < n {
                let ch = s[i]
                if ch.value >= 48 && ch.value <= 57 { i += 1 }
                else if ch == "." && !dot { dot = true; i += 1 }
                else { break }
            }
            var str = ""
            for k in st..<i { str.unicodeScalars.append(s[k]) }
            return CGFloat(Double(str) ?? 0)
        }
        func flag() -> Bool {
            skipSep()
            let v = s[i] == "1"
            i += 1
            return v
        }
        func isLetter(_ u: Unicode.Scalar) -> Bool { (u.value >= 65 && u.value <= 90) || (u.value >= 97 && u.value <= 122) }

        while true {
            skipSep()
            if i >= n { break }
            let ch = s[i]
            if isLetter(ch) { cmd = Character(ch); i += 1 }
            else if cmd == " " { break }
            let wasCubic = ctl
            ctl = false
            switch cmd {
            case "M", "m":
                var x = num(), y = num()
                if cmd == "m" { x += cx; y += cy }
                p.move(to: CGPoint(x: x, y: y)); cx = x; cy = y; sx = x; sy = y
                cmd = (cmd == "M") ? "L" : "l"
            case "L", "l":
                var x = num(), y = num()
                if cmd == "l" { x += cx; y += cy }
                p.addLine(to: CGPoint(x: x, y: y)); cx = x; cy = y
            case "H", "h":
                var x = num()
                if cmd == "h" { x += cx }
                p.addLine(to: CGPoint(x: x, y: cy)); cx = x
            case "V", "v":
                var y = num()
                if cmd == "v" { y += cy }
                p.addLine(to: CGPoint(x: cx, y: y)); cy = y
            case "C", "c":
                var x1 = num(), y1 = num(), x2 = num(), y2 = num(), x = num(), y = num()
                if cmd == "c" { x1 += cx; y1 += cy; x2 += cx; y2 += cy; x += cx; y += cy }
                p.addCurve(to: CGPoint(x: x, y: y), control1: CGPoint(x: x1, y: y1), control2: CGPoint(x: x2, y: y2))
                cx = x; cy = y; lcx = x2; lcy = y2; ctl = true
            case "S", "s":
                var x2 = num(), y2 = num(), x = num(), y = num()
                if cmd == "s" { x2 += cx; y2 += cy; x += cx; y += cy }
                let x1 = wasCubic ? 2 * cx - lcx : cx
                let y1 = wasCubic ? 2 * cy - lcy : cy
                p.addCurve(to: CGPoint(x: x, y: y), control1: CGPoint(x: x1, y: y1), control2: CGPoint(x: x2, y: y2))
                cx = x; cy = y; lcx = x2; lcy = y2; ctl = true
            case "Q", "q":
                var x1 = num(), y1 = num(), x = num(), y = num()
                if cmd == "q" { x1 += cx; y1 += cy; x += cx; y += cy }
                p.addQuadCurve(to: CGPoint(x: x, y: y), control: CGPoint(x: x1, y: y1))
                cx = x; cy = y
            case "A", "a":
                let rx0 = num(), ry0 = num()
                _ = num() // dönüş (hep 0)
                let fa = flag(), fs = flag()
                var x = num(), y = num()
                if cmd == "a" { x += cx; y += cy }
                arc(p, cx, cy, rx0, ry0, fa, fs, x, y)
                cx = x; cy = y
            case "Z", "z":
                p.closeSubpath(); cx = sx; cy = sy
                cmd = " "
            default:
                return p
            }
        }
        return p
    }

    /// SVG uç-nokta yayını bezier parçalarına çevirir.
    private static func arc(_ p: CGMutablePath, _ x1: CGFloat, _ y1: CGFloat, _ rx0: CGFloat, _ ry0: CGFloat,
                            _ fa: Bool, _ fs: Bool, _ x2: CGFloat, _ y2: CGFloat) {
        if x1 == x2 && y1 == y2 { return }
        var rx = abs(rx0), ry = abs(ry0)
        if rx == 0 || ry == 0 { p.addLine(to: CGPoint(x: x2, y: y2)); return }
        let dx = (x1 - x2) / 2, dy = (y1 - y2) / 2
        let lam = (dx * dx) / (rx * rx) + (dy * dy) / (ry * ry)
        if lam > 1 { let s = sqrt(lam); rx *= s; ry *= s }
        let rx2 = rx * rx, ry2 = ry * ry
        let num = rx2 * ry2 - rx2 * dy * dy - ry2 * dx * dx
        let den = rx2 * dy * dy + ry2 * dx * dx
        let sign: CGFloat = (fa == fs) ? -1 : 1
        let coef = sign * sqrt(max(0, num / den))
        let cxp = coef * (rx * dy / ry)
        let cyp = coef * (-ry * dx / rx)
        let ccx = cxp + (x1 + x2) / 2
        let ccy = cyp + (y1 + y2) / 2
        let t1 = atan2((dy - cyp) / ry, (dx - cxp) / rx)
        let t2 = atan2((-dy - cyp) / ry, (-dx - cxp) / rx)
        var dt = t2 - t1
        if !fs && dt > 0 { dt -= 2 * .pi } else if fs && dt < 0 { dt += 2 * .pi }

        let segs = max(1, Int(ceil(abs(dt) / (.pi / 2))))
        let step = dt / CGFloat(segs)
        let alpha = 4.0 / 3.0 * tan(step / 4)
        var t = t1
        for _ in 0..<segs {
            let ta = t, tb = t + step
            let p0 = CGPoint(x: ccx + rx * cos(ta), y: ccy + ry * sin(ta))
            let d0 = CGPoint(x: -rx * sin(ta), y: ry * cos(ta))
            let p3 = CGPoint(x: ccx + rx * cos(tb), y: ccy + ry * sin(tb))
            let d3 = CGPoint(x: -rx * sin(tb), y: ry * cos(tb))
            if t == t1 { p.addLine(to: p0) }
            p.addCurve(to: p3,
                       control1: CGPoint(x: p0.x + alpha * d0.x, y: p0.y + alpha * d0.y),
                       control2: CGPoint(x: p3.x - alpha * d3.x, y: p3.y - alpha * d3.y))
            t = tb
        }
    }
}

// MARK: - Çizgi film ikonları

struct IconDef {
    let shape: String
    let color: String
    let badge: String
    let rot: CGFloat
    init(_ shape: String, _ color: String, _ badge: String = "", _ rot: CGFloat = 0) {
        self.shape = shape; self.color = color; self.badge = badge; self.rot = rot
    }
}

enum Glyphs {
    private final class Elem {
        let path: CGPath
        let fill: String?
        let stroke: String?
        let strokeW: CGFloat?
        init(path: CGPath, fill: String?, stroke: String?, strokeW: CGFloat?) {
            self.path = path; self.fill = fill; self.stroke = stroke; self.strokeW = strokeW
        }
    }

    private static var parsed: [String: [Elem]] = [:]
    private static let tagRe = try! NSRegularExpression(pattern: "<(path|circle|rect)\\s([^>]*?)/?>")
    private static let attrRe = try! NSRegularExpression(pattern: "([a-zA-Z][\\w-]*)=\"([^\"]*)\"")
    private static let emojiRe: NSRegularExpression = {
        let alt = emojiIcons.keys.map { NSRegularExpression.escapedPattern(for: $0) }.joined(separator: "|")
        return try! NSRegularExpression(pattern: "(" + alt + ")")
    }()
    private static var richCache: [String: [(String, String?)]] = [:]

    /// Metni [(parça, emojiAnahtarı?)] listesine böler.
    static func splitRich(_ text: String) -> [(String, String?)] {
        if let r = richCache[text] { return r }
        let clean = text.replacingOccurrences(of: "\u{FE0F}", with: "")
        let ns = clean as NSString
        var out: [(String, String?)] = []
        var last = 0
        for m in emojiRe.matches(in: clean, range: NSRange(location: 0, length: ns.length)) {
            if m.range.location > last { out.append((ns.substring(with: NSRange(location: last, length: m.range.location - last)), nil)) }
            let v = ns.substring(with: m.range)
            out.append((v, v))
            last = m.range.location + m.range.length
        }
        if last < ns.length { out.append((ns.substring(from: last), nil)) }
        if richCache.count > 400 { richCache.removeAll() }
        richCache[text] = out
        return out
    }

    private static func elems(_ name: String) -> [Elem] {
        if let e = parsed[name] { return e }
        guard let src = glyphRaw[name] else { parsed[name] = []; return [] }
        let ns = src as NSString
        var list: [Elem] = []
        for m in tagRe.matches(in: src, range: NSRange(location: 0, length: ns.length)) {
            let tag = ns.substring(with: m.range(at: 1))
            let attrStr = ns.substring(with: m.range(at: 2)) as NSString
            var attrs: [String: String] = [:]
            for a in attrRe.matches(in: attrStr as String, range: NSRange(location: 0, length: attrStr.length)) {
                attrs[attrStr.substring(with: a.range(at: 1))] = attrStr.substring(with: a.range(at: 2))
            }
            func f(_ k: String) -> CGFloat { CGFloat(Double(attrs[k] ?? "0") ?? 0) }
            var path: CGPath
            switch tag {
            case "path": path = SvgPath.parse(attrs["d"] ?? "")
            case "circle":
                path = CGPath(ellipseIn: CGRect(x: f("cx") - f("r"), y: f("cy") - f("r"), width: 2 * f("r"), height: 2 * f("r")), transform: nil)
            default:
                let r = min(f("rx"), min(f("width"), f("height")) / 2)
                path = CGPath(roundedRect: CGRect(x: f("x"), y: f("y"), width: f("width"), height: f("height")),
                              cornerWidth: r, cornerHeight: r, transform: nil)
            }
            list.append(Elem(path: path, fill: attrs["fill"], stroke: attrs["stroke"],
                             strokeW: attrs["stroke-width"].flatMap { Double($0) }.map { CGFloat($0) }))
        }
        parsed[name] = list
        return list
    }

    /// 32x32 birim uzayında glif çizer (mevcut dönüşüme göre).
    static func drawGlyph(_ c: Canvas, _ name: String, _ fill: UIColor, _ strokeW: CGFloat, _ rot: CGFloat) {
        let list = elems(name)
        c.saveGState()
        if rot != 0 {
            c.translateBy(x: 16, y: 16); c.rotate(by: rot * .pi / 180); c.translateBy(x: -16, y: -16)
        }
        for e in list {
            let f: UIColor? = (e.fill == nil) ? fill : (e.fill == "none" ? nil : Pal.c(e.fill!))
            if let f = f {
                c.setFillColor(f.cgColor)
                c.addPath(e.path)
                c.fillPath()
            }
            if e.stroke != "none" {
                c.setStrokeColor((e.stroke == nil ? Pal.INK : Pal.c(e.stroke!)).cgColor)
                c.setLineWidth(e.strokeW ?? strokeW)
                c.setLineJoin(.round)
                c.setLineCap(.round)
                c.addPath(e.path)
                c.strokePath()
            }
        }
        c.restoreGState()
    }

    /// Yetenek ikonu: sol-üst (x,y), kenar uzunluğu size.
    static func drawSkillIcon(_ c: Canvas, _ skillId: String, _ x: CGFloat, _ y: CGFloat, _ size: CGFloat) {
        guard let d = skillIcons[skillId] else { return }
        c.saveGState()
        c.translateBy(x: x, y: y)
        let s = size / 32
        c.scaleBy(x: s, y: s)
        drawGlyph(c, d.shape, Pal.c(d.color), 2, d.rot)
        if !d.badge.isEmpty {
            c.setFillColor(UIColor.white.cgColor)
            c.fillEllipse(in: CGRect(x: 18, y: 18, width: 14, height: 14))
            c.setStrokeColor(Pal.INK.cgColor)
            c.setLineWidth(1.8)
            c.strokeEllipse(in: CGRect(x: 18, y: 18, width: 14, height: 14))
            let fs: CGFloat = d.badge.count > 1 ? 8 : 10
            let f = UIFont.systemFont(ofSize: fs, weight: .bold)
            let w = (d.badge as NSString).size(withAttributes: [.font: f]).width
            // 28.4 = taban çizgisi
            (d.badge as NSString).draw(at: CGPoint(x: 25 - w / 2, y: 28.4 - f.ascender),
                                       withAttributes: [.font: f, .foregroundColor: Pal.INK])
        }
        c.restoreGState()
    }

    /// Emoji karşılığı çizgi film ikonu. (x,y) sol-üst, size = görünür kenar.
    static func drawEmoji(_ c: Canvas, _ key: String, _ x: CGFloat, _ y: CGFloat, _ size: CGFloat) {
        guard let d = emojiIcons[key.replacingOccurrences(of: "\u{FE0F}", with: "")] else { return }
        c.saveGState()
        c.translateBy(x: x, y: y)
        let s = size / 38
        c.scaleBy(x: s, y: s)
        c.translateBy(x: 3, y: 3)
        drawGlyph(c, d.shape, Pal.c(d.color), 2.6, d.rot)
        c.restoreGState()
    }
}
