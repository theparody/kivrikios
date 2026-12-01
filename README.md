# Kıvrık Yılan — iOS (Swift)

Android sürümünün (Kotlin, Canvas) birebir Swift/UIKit portu. Harici kütüphane yok; her şey Core Graphics ile çizilir, sesler kodla üretilir.

## Çalıştırma
1. `brew install xcodegen`
2. Bu klasörde: `xcodegen generate` → `Kivrik.xcodeproj` oluşur
3. Xcode'da aç, Signing & Capabilities'den kendi Team'ini seç, cihaza/simülatöre çalıştır (iOS 14+).

## Dosya eşlemesi
| Android | iOS |
|---|---|
| State.kt, Skills.kt, Prestige.kt | Core.swift + GeneratedData/GeneratedPrestige.swift (betikle üretildi) |
| Game.kt | Game.swift |
| Board.kt | Board.swift |
| Glyphs.kt, Ink.kt | Ink.swift (+ GeneratedData.swift) |
| Sfx.kt | Sfx.swift (AVAudioEngine + Haptics) |
| GameView.kt, MainActivity.kt | GameView.swift, AppDelegate.swift |

## Notlar
- Kayıt: UserDefaults (Android kaydıyla uyumlu değil, sıfırdan başlar).
- Çentik/Dynamic Island için safe area içine yerleşir.
- Geri tuşu yok; menü için sağ üstteki ⏸ düğmesi.
