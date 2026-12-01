import AVFoundation
import UIKit

/// Çizgi film ses efektleri. Efektler açılışta arka planda PCM olarak sentezlenir ve
/// AVAudioEngine üzerinde çalınır. Harici ses dosyası yok.
final class Sfx {
    static let shared = Sfx()

    private static let rate: Double = 22050

    var enabled = true

    private struct Tone {
        let f0: Float, f1: Float, dur: Float
        let type: Character
        let vol: Float, delay: Float
    }

    private let engine = AVAudioEngine()
    private var nodes: [AVAudioPlayerNode] = []
    private var nextNode = 0
    private var buffers: [String: AVAudioPCMBuffer] = [:]
    private let lock = NSLock()
    private let format = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: Sfx.rate, channels: 1, interleaved: false)!
    private let queue = DispatchQueue(label: "kivrik.sfx")
    private var started = false

    // MARK: sentez

    private func render(_ tones: [Tone]) -> AVAudioPCMBuffer {
        let rate = Float(Sfx.rate)
        var total: Float = 0
        for t in tones { total = max(total, t.delay + t.dur + 0.03) }
        let n = Int(total * rate)
        var mix = [Float](repeating: 0, count: n)
        for t in tones {
            let start = Int(t.delay * rate)
            let len = Int((t.dur + 0.02) * rate)
            var phase: Double = 0
            let f1 = max(40, t.f1)
            for i in 0..<len {
                let idx = start + i
                if idx >= n { break }
                let time = Float(i) / rate
                let pos = min(1, time / t.dur)
                let freq = t.f0 * powf(f1 / t.f0, pos)
                phase += Double(freq) / Sfx.rate
                let ph = Float(phase - floor(phase))
                let w: Float
                switch t.type {
                case "s": w = sinf(2 * .pi * ph)
                case "t": w = 4 * abs(ph - 0.5) - 1
                case "w": w = 2 * ph - 1
                default: w = ph < 0.5 ? 1 : -1 // kare
                }
                // zarf: 15ms yükseliş, sonra üstel sönüm
                let g: Float
                if time < 0.015 { g = 0.001 + (t.vol - 0.001) * (time / 0.015) }
                else if time < t.dur { g = t.vol * powf(0.001 / t.vol, (time - 0.015) / max(0.001, t.dur - 0.015)) }
                else { g = 0 }
                mix[idx] += w * g
            }
        }
        let buf = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(max(1, n)))!
        buf.frameLength = AVAudioFrameCount(n)
        let ch = buf.floatChannelData![0]
        for i in 0..<n { ch[i] = max(-1, min(1, mix[i])) * 0.97 }
        return buf
    }

    private func T(_ f0: Float, _ f1: Float, _ dur: Float, _ type: Character, _ vol: Float, _ delay: Float) -> Tone {
        Tone(f0: f0, f1: f1, dur: dur, type: type, vol: vol, delay: delay)
    }

    private func buildBank() -> [String: AVAudioPCMBuffer] {
        var bank: [String: AVAudioPCMBuffer] = [:]
        bank["eat"] = render([T(340, 620, 0.08, "t", 0.14, 0), T(520, 880, 0.09, "s", 0.11, 0.055)])
        bank["eatGold"] = render([
            T(340, 620, 0.08, "t", 0.14, 0), T(520, 880, 0.09, "s", 0.11, 0.055),
            T(880, 1320, 0.14, "t", 0.12, 0.11), T(1174, 1760, 0.18, "s", 0.10, 0.18),
        ])
        bank["turn"] = render([T(250, 410, 0.065, "s", 0.075, 0)])
        bank["bounce"] = render([T(190, 520, 0.16, "t", 0.14, 0), T(480, 310, 0.12, "s", 0.10, 0.12)])
        bank["bonk"] = render([
            T(160, 65, 0.14, "w", 0.13, 0), T(220, 460, 0.12, "t", 0.13, 0.06),
            T(460, 150, 0.24, "s", 0.14, 0.16),
        ])
        bank["pop"] = render([T(420, 840, 0.09, "s", 0.13, 0), T(660, 1180, 0.14, "t", 0.11, 0.07)])
        bank["hit"] = render([T(300, 190, 0.05, "q", 0.045, 0)])
        bank["zap"] = render([T(1500, 180, 0.2, "w", 0.08, 0), T(900, 120, 0.14, "q", 0.05, 0.05)])
        bank["boom"] = render([T(130, 40, 0.25, "w", 0.11, 0)])
        bank["nope"] = render([T(210, 140, 0.12, "q", 0.07, 0)])
        let notes: [Float] = [523, 659, 784, 1046]
        bank["rain"] = render((0..<4).map { T(notes[$0], notes[$0] * 1.1, 0.1, "s", 0.09, Float($0) * 0.05) })
        return bank
    }

    // MARK: yaşam döngüsü

    /// Uygulama açılırken bir kez çağrılır. Sentez arka planda yapılır.
    func start() {
        if started { return }
        started = true
        try? AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
        for _ in 0..<8 {
            let node = AVAudioPlayerNode()
            engine.attach(node)
            engine.connect(node, to: engine.mainMixerNode, format: format)
            nodes.append(node)
        }
        NotificationCenter.default.addObserver(self, selector: #selector(interrupted(_:)),
                                               name: AVAudioSession.interruptionNotification, object: nil)
        queue.async { [weak self] in
            guard let self = self else { return }
            let bank = self.buildBank()
            self.lock.lock(); self.buffers = bank; self.lock.unlock()
            self.ensureEngine()
        }
    }

    @objc private func interrupted(_ n: Notification) {
        queue.async { [weak self] in self?.ensureEngine() }
    }

    /// Uygulama ön plana dönünce çağır.
    func resume() {
        queue.async { [weak self] in
            try? AVAudioSession.sharedInstance().setActive(true)
            self?.ensureEngine()
        }
    }

    private func ensureEngine() {
        if engine.isRunning { return }
        engine.prepare()
        try? engine.start()
    }

    // MARK: çalma

    private func play(_ key: String) {
        if !enabled { return }
        lock.lock(); let buf = buffers[key]; lock.unlock()
        guard let b = buf else { return }
        queue.async { [weak self] in
            guard let self = self else { return }
            self.ensureEngine()
            if !self.engine.isRunning { return }
            let node = self.nodes[self.nextNode]
            self.nextNode = (self.nextNode + 1) % self.nodes.count
            node.scheduleBuffer(b, at: nil, options: .interrupts, completionHandler: nil)
            if !node.isPlaying { node.play() }
        }
    }

    func eat(golden: Bool = false) { play(golden ? "eatGold" : "eat") }
    func turn() { play("turn") }
    func bounce() { play("bounce") }
    func bonk() { play("bonk") }
    func pop() { play("pop") }
    func hit() { play("hit") }
    func zap() { play("zap") }
    func boom() { play("boom") }
    func nope() { play("nope") }
    func rain() { play("rain") }
}

/// Dokunsal geri bildirim (Android Vibrator karşılığı).
enum Haptics {
    private static let light = UIImpactFeedbackGenerator(style: .light)
    private static let medium = UIImpactFeedbackGenerator(style: .medium)
    private static let notify = UINotificationFeedbackGenerator()

    static func prepare() { light.prepare(); medium.prepare(); notify.prepare() }

    static func tap(_ ms: Int) {
        if ms >= 20 { medium.impactOccurred() } else { light.impactOccurred() }
    }

    static func nope() { notify.notificationOccurred(.warning) }
}
