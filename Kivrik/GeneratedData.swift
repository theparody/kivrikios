// AUTO-GENERATED from Skills.kt / Glyphs.kt — do not hand edit.
import Foundation
import CoreGraphics

let allSkills: [Skill] = [
    Skill(id: "right", name: "Sağa Sürünme (→)", branch: "Kök Yetenek", icon: "➡️", parent: nil, costs: [0], desc: "Yılanın sağa doğru neşeyle sürünmesini sağlar. Her maceranın başlangıcı!", x: 1135.2, y: 70.0),
    Skill(id: "down", name: "Aşağı Dönüş (↓)", branch: "Temel Hareket", icon: "⬇️", parent: "right", costs: [1], desc: "Aşağı doğru kıvrılmayı açar! Bu yeteneği açınca yetenek ağacı yeni dallara budaklanır.", x: 1135.2, y: 178.0),
    Skill(id: "up", name: "Yukarı Dönüş (↑)", branch: "Sol Dal • Yön & Hayatta Kalma", icon: "⬆️", parent: "down", costs: [2], desc: "Yukarı doğru gidebilmeyi açar. Artık bahçede dikey manevra yapabilirsin!", x: 990.0, y: 286.0),
    Skill(id: "left", name: "Sola Dönüş (←)", branch: "Sol Dal • Yön & Hayatta Kalma", icon: "⬅️", parent: "up", costs: [4], desc: "Sola gitmeyi açarak tam 4 yön kontrolü kazanırsın!", x: 990.0, y: 394.0),
    Skill(id: "wallCushion", name: "Duvar Yastığı", branch: "Sol Dal • Yön & Hayatta Kalma", icon: "🛡️", parent: "left", costs: [10], desc: "Çite çarpınca ölmez, otomatik güvenli yöne dönersin! Tur başına tek hakkın vardır (Hazırlık Çantası ile artar).", x: 700.0, y: 502.0),
    Skill(id: "shockCushion", name: "Yastık Şoku", branch: "Sol Dal • Yön & Hayatta Kalma", icon: "🔔", parent: "wallCushion", costs: [150, 400, 1000], desc: "Duvar Yastığı çalışınca sahadaki tüm elmalara 2 / 4 / 6 hasar verir.", x: 270.0, y: 610.0),
    Skill(id: "startKit", name: "Hazırlık Çantası", branch: "Sol Dal • Yön & Hayatta Kalma", icon: "🎒", parent: "shockCushion", costs: [300, 900, 2500], desc: "Yastık, portal geçiş ve hayalet kuyruğun tur başına hak sayısı: 1 / 2 / 3. Her biri kendi hakkını harcar. Anka Kuşu ayrıdır.", x: 270.0, y: 718.0),
    Skill(id: "wallWrap", name: "Duvardan Geçiş", branch: "Sol Dal • Yön & Hayatta Kalma", icon: "🌀", parent: "wallCushion", costs: [40], desc: "Ahşap çitlerden portal gibi geçip karşı taraftan çıkarsın! Tur başına tek hakkın vardır (Hazırlık Çantası ile artar).", x: 431.0, y: 610.0),
    Skill(id: "portalLoot", name: "Portal Ganimeti", branch: "Sol Dal • Yön & Hayatta Kalma", icon: "💰", parent: "wallWrap", costs: [250, 700, 1800], desc: "Portaldan her geçişte küçük bir elma ödülü kazanırsın (seviyeyle artar).", x: 362.0, y: 718.0),
    Skill(id: "ghostTail", name: "Hayalet Kuyruk", branch: "Sol Dal • Yön & Hayatta Kalma", icon: "👻", parent: "wallWrap", costs: [60], desc: "Kendi kuyruğundan şeffaf geçebilirsin (kısa süre dokunulmazlık)! Tur başına tek hakkın vardır (Hazırlık Çantası ile artar).", x: 500.0, y: 718.0),
    Skill(id: "ghostFeast", name: "Hayalet Ziyafeti", branch: "Sol Dal • Yön & Hayatta Kalma", icon: "🍽️", parent: "ghostTail", costs: [300, 800, 2000], desc: "Hayalet modundayken yediğin elmalar %15 / %30 / %45 daha değerli olur.", x: 454.0, y: 826.0),
    Skill(id: "cushionRegen", name: "Yenilenen Yastık", branch: "Sol Dal • Yön & Hayatta Kalma", icon: "🧯", parent: "ghostTail", costs: [300, 800, 2000], desc: "Her 53 / 48 / 43 elmada 1 yastık hakkı geri gelir (hak üst sınırını geçmez).", x: 546.0, y: 826.0),
    Skill(id: "portalRegen", name: "Portal Yenileme", branch: "Sol Dal • Yön & Hayatta Kalma", icon: "🔮", parent: "cushionRegen", costs: [400, 1100, 2600], desc: "Her 73 / 66 / 59 elmada 1 portal hakkı geri gelir (hak üst sınırını geçmez).", x: 546.0, y: 934.0),
    Skill(id: "phoenix", name: "Anka Kuşu", branch: "Sol Dal • Yön & Hayatta Kalma", icon: "🔥", parent: "portalRegen", costs: [15000], desc: "Ölümcül çarpışmada küllerinden bir kez doğarsın! Tur başına sadece 1 can hakkı verir.", x: 546.0, y: 1042.0),
    Skill(id: "sharpTeeth", name: "Keskin Diş", branch: "Saldırı Dalı • Diş & Hasar", icon: "🦷", parent: "down", costs: [20, 60, 160, 400, 900], desc: "Elmalar artık canlı! Her ısırığının hasarı +1 artar. Elmalar tur ilerledikçe sertleşir.", x: 1174.0, y: 286.0),
    Skill(id: "critBite", name: "Kritik Isırık", branch: "Saldırı Dalı • Diş & Hasar", icon: "💥", parent: "sharpTeeth", costs: [80, 220, 500, 1100], desc: "Isırığın %4 / %8 / %12 / %16 şansla 3 kat hasar vurur.", x: 1082.0, y: 394.0),
    Skill(id: "executioner", name: "Cellat", branch: "Saldırı Dalı • Diş & Hasar", icon: "🪓", parent: "critBite", costs: [3000, 8000, 18000], desc: "Isırıktan sonra canı %5 / %10 / %15 altına düşen elma anında yutulur.", x: 1082.0, y: 502.0),
    Skill(id: "venom", name: "Zehirli Diş", branch: "Saldırı Dalı • Diş & Hasar", icon: "☠️", parent: "sharpTeeth", costs: [100, 260, 600, 1400], desc: "Isırdığın elma zehirlenir ve 4 / 6 / 8 / 10 adım boyunca her adımda 1 can kaybeder.", x: 1174.0, y: 394.0),
    Skill(id: "explosive", name: "Patlayıcı Elma", branch: "Saldırı Dalı • Diş & Hasar", icon: "🧨", parent: "venom", costs: [500, 1300, 3000], desc: "Yutulan elma patlar! Çevresindeki elmalara 1 / 2 / 3 hasar verir.", x: 1174.0, y: 502.0),
    Skill(id: "bodyBite", name: "Gövde Isırığı", branch: "Saldırı Dalı • Diş & Hasar", icon: "🐛", parent: "sharpTeeth", costs: [150, 400, 1000], desc: "Gövdenin ilk 2 / 4 / 6 parçası da üzerinden geçtiği elmalara hasar verir.", x: 1266.0, y: 394.0),
    Skill(id: "softApples", name: "Yumuşak Elmalar", branch: "Saldırı Dalı • Diş & Hasar", icon: "🍑", parent: "bodyBite", costs: [700, 1600, 3600, 8000], desc: "Elmalar tur içinde çok daha geç sertleşir (elma canı artışı yavaşlar).", x: 1266.0, y: 502.0),
    Skill(id: "moreApples", name: "Bereketli Bahçe", branch: "Orta Dal • Elma & Zenginlik", icon: "🍏", parent: "down", costs: [2, 4, 8, 14, 22], desc: "Sahada aynı anda bulunan elma sayısını seviye başına +1 artırır.", x: 1438.5, y: 286.0),
    Skill(id: "doubleTaste", name: "Çifte Lezzet", branch: "Orta Dal • Elma & Zenginlik", icon: "🍒", parent: "moreApples", costs: [10, 18, 28, 42], desc: "Yediğin elmanın değerini ikiye katlama şansı verir (+%2 / seviye).", x: 1358.0, y: 394.0),
    Skill(id: "splitApple", name: "Çoğalan Elma", branch: "Orta Dal • Elma & Zenginlik", icon: "🧬", parent: "doubleTaste", costs: [200, 600, 1500], desc: "Yutulan elma %2 / %3 / %4 şansla 2 yeni elmaya bölünür.", x: 1358.0, y: 502.0),
    Skill(id: "appleValue", name: "Sulu Elmalar", branch: "Orta Dal • Elma & Zenginlik", icon: "🍎", parent: "moreApples", costs: [3, 6, 12, 20, 32], desc: "Her elmanın verdiği değeri seviye başına +1 artırır. Çok daha hızlı zengin ol!", x: 1519.0, y: 394.0),
    Skill(id: "goldenApple", name: "Altın Elma", branch: "Orta Dal • Elma & Zenginlik", icon: "🌟", parent: "appleValue", costs: [10, 20, 35], desc: "5 kat değerinde, 2 kat canlı parlayan Altın Elma çıkma şansı ekler (%2 / %4 / %6).", x: 1519.0, y: 502.0),
    Skill(id: "magnet", name: "Elma Mıknatısı", branch: "Orta Dal • Elma & Zenginlik", icon: "🧲", parent: "goldenApple", costs: [18, 32, 50], desc: "Çekim alanına giren elmalar yılana doğru kayar ve her adımda senin ısırık hasarının %10 / %25 / %50'si kadar (en az 1, yukarı yuvarlanır) hasar alır; canı biten elma yutulur! Çekim alanı: 1 / 1,5 / 2 kare.", x: 1519.0, y: 610.0),
    Skill(id: "magnetPower", name: "Güçlü Mıknatıs", branch: "Orta Dal • Elma & Zenginlik", icon: "🔋", parent: "magnet", costs: [200, 600, 1500], desc: "Mıknatısın her adımda verdiği hasar +1 / +2 / +3 artar.", x: 1450.0, y: 718.0),
    Skill(id: "goldenMagnet", name: "Altın Çekim", branch: "Orta Dal • Elma & Zenginlik", icon: "🧿", parent: "magnetPower", costs: [350, 1000], desc: "Mıknatıs, altın ve elmas elmaları %50 / %100 daha uzaktan yakalar.", x: 1450.0, y: 826.0),
    Skill(id: "comboChain", name: "Kombo Zinciri", branch: "Orta Dal • Elma & Zenginlik", icon: "🔗", parent: "magnet", costs: [60, 100, 150], desc: "Elmaları peş peşe hızlı yersen 3. elmadan itibaren her kombo basamağında bonus kazanırsın.", x: 1588.0, y: 718.0),
    Skill(id: "comboSaver", name: "Kombo Koruyucu", branch: "Orta Dal • Elma & Zenginlik", icon: "⏱️", parent: "comboChain", costs: [150, 450, 1100], desc: "Kombo süren 4 / 8 / 12 adım uzar, zincir daha zor kopar.", x: 1588.0, y: 826.0),
    Skill(id: "goldenValue", name: "Altın Dokunuş", branch: "Orta Dal • Elma & Zenginlik", icon: "👑", parent: "comboSaver", costs: [90, 140, 200], desc: "Altın Elmaların değeri seviye başına +1,5 kat daha artar (5x → 6,5x → 8x → 9,5x).", x: 1588.0, y: 934.0),
    Skill(id: "goldRush", name: "Altın Hücum", branch: "Orta Dal • Elma & Zenginlik", icon: "🏅", parent: "goldenValue", costs: [400, 1200, 3000], desc: "Altın elma yedikten sonraki 3 / 5 / 7 elma 2 kat değerli olur.", x: 1542.0, y: 1042.0),
    Skill(id: "appleRain", name: "Elma Yağmuru", branch: "Orta Dal • Elma & Zenginlik", icon: "🌧️", parent: "goldRush", costs: [4000, 9000], desc: "Her 8 elma yediğinde gökten bahçeye ekstra elmalar yağar! (+2 / +4 elma)", x: 1542.0, y: 1150.0),
    Skill(id: "consolation", name: "Teselli Ödülü", branch: "Orta Dal • Elma & Zenginlik", icon: "🎁", parent: "goldenValue", costs: [100, 150, 220], desc: "Çarpıp turu bitirince o turdaki kazancının %8 / %16 / %24'ü kadar ekstra elma alırsın.", x: 1634.0, y: 1042.0),
    Skill(id: "globalBoost", name: "Usta Bahçıvan", branch: "Orta Dal • Elma & Zenginlik", icon: "🧑‍🌾", parent: "consolation", costs: [1500, 4000, 9000, 20000, 42000], desc: "Tüm elma kazançların seviye başına %10 artar.", x: 1634.0, y: 1150.0),
    Skill(id: "lightning", name: "Yıldırım", branch: "Fırtına Dalı • Yıldırım", icon: "⚡", parent: "down", costs: [60, 160, 400, 900, 2000], desc: "Gökten rastgele bir elmaya yıldırım düşer! Aralık: 60 / 56 / 52 / 45 / 40 adım. Hasar: 2 / 3 / 4 / 5 / 6.", x: 1772.0, y: 286.0),
    Skill(id: "chainLightning", name: "Zincir Şimşek", branch: "Fırtına Dalı • Yıldırım", icon: "🌩️", parent: "lightning", costs: [300, 800, 2000], desc: "Yıldırım yakındaki +1 / +2 / +3 elmaya daha atlar (hasarın %60'ı).", x: 1726.0, y: 394.0),
    Skill(id: "lightningBounty", name: "Şimşek Bereketi", branch: "Fırtına Dalı • Yıldırım", icon: "🎆", parent: "chainLightning", costs: [600, 1500, 3500], desc: "Yıldırımla yutulan elmalar %10 / %12 / %15 daha değerlidir.", x: 1726.0, y: 502.0),
    Skill(id: "stormCharge", name: "Fırtına Şarjı", branch: "Fırtına Dalı • Yıldırım", icon: "🔌", parent: "lightning", costs: [400, 1100, 2600], desc: "Altın elma yediğinde 1 / 2 / 3 ekstra yıldırım düşer.", x: 1818.0, y: 394.0),
    Skill(id: "speedGear", name: "Hız Vitesi", branch: "Sağ Dal • Kolay Oynanış & Hız", icon: "⚡", parent: "down", costs: [3, 8, 16], desc: "Yılan hızını artırır ve oyun altında Hız Seçici (Yavaş / Normal / Turbo) açar! Turbo modunda elmalar %5 / %10 / %30 daha değerli olur.", x: 1910.0, y: 286.0),
    Skill(id: "shortTail", name: "Kısa Kuyruk", branch: "Sağ Dal • Kolay Oynanış & Hız", icon: "✂️", parent: "speedGear", costs: [6, 14, 26], desc: "Elma yediğinde kuyruğun daha yavaş uzar (her 2/3/4 elmada 1 uzar). Oynamak çok rahatlar!", x: 1910.0, y: 394.0),
    Skill(id: "wideField", name: "Geniş Çayır", branch: "Sağ Dal • Kolay Oynanış & Hız", icon: "🌻", parent: "shortTail", costs: [12, 28], desc: "Oyun ızgarasını büyüterek daha ferah ve rahat bir bahçe açar.", x: 1910.0, y: 502.0),
    Skill(id: "tailTrim", name: "Kuyruk Makası", branch: "Sağ Dal • Kolay Oynanış & Hız", icon: "🪚", parent: "wideField", costs: [300, 900, 2200], desc: "Altın elma yediğinde kuyruğun 1 / 1 / 2 kare kısalır (en az 6 kare kalır).", x: 1910.0, y: 610.0),
    Skill(id: "slowMo", name: "Ağır Çekim", branch: "Sağ Dal • Kolay Oynanış & Hız", icon: "🐌", parent: "tailTrim", costs: [30, 55, 85], desc: "Elma yedikten sonra yılan kısa süre yavaşlar, böylece dönüş yapmak kolaylaşır (2 / 3 / 4 adım).", x: 1910.0, y: 718.0),
    Skill(id: "luckyClover", name: "Dört Yapraklı Yonca", branch: "Şans Dalı • Hazine & Ekonomi", icon: "🍀", parent: "down", costs: [60, 200, 600], desc: "Altın elma, Elmas elma, kritik ve çifte lezzet şansların %3 / %6 / %12 artar.", x: 2094.0, y: 286.0),
    Skill(id: "discount", name: "Esnaf İndirimi", branch: "Şans Dalı • Hazine & Ekonomi", icon: "🏷️", parent: "luckyClover", costs: [120, 400, 1200, 3500, 9000], desc: "Tüm yeteneklerin bedeli seviye başına %3 ucuzlar (en fazla %15).", x: 2002.0, y: 394.0),
    Skill(id: "gemApple", name: "Elmas Elma", branch: "Şans Dalı • Hazine & Ekonomi", icon: "💎", parent: "luckyClover", costs: [250, 700, 1800, 4500], desc: "Sahada %0,8 / %1,6 / %2,4 / %3,2 şansla 20 kat değerli, 3 kat canlı Elmas Elma çıkar.", x: 2094.0, y: 394.0),
    Skill(id: "harvestMoon", name: "Hasat Ayı", branch: "Şans Dalı • Hazine & Ekonomi", icon: "🌕", parent: "gemApple", costs: [500, 1400, 3500], desc: "Her 25. elmada o elmanın değerinin 2 / 3 / 4 katı kadar bonus kazanırsın.", x: 2094.0, y: 502.0),
    Skill(id: "interest", name: "Faiz", branch: "Şans Dalı • Hazine & Ekonomi", icon: "🏦", parent: "harvestMoon", costs: [1200, 3200, 8000, 18000], desc: "Her tur başında bankandaki elmaların %0,4 / %0,8 / %1,2 / %1,6'sı kadar faiz alırsın (üst sınırı var). Faiz yalnızca en az 5 elma yediğin bir turdan sonra ödenir.", x: 2094.0, y: 610.0),
    Skill(id: "orchard", name: "Fidan", branch: "Şans Dalı • Hazine & Ekonomi", icon: "🌳", parent: "luckyClover", costs: [120, 350, 900], desc: "Bahçede zamanla kendiliğinden ekstra elma biter (100 / 90 / 80 adımda bir).", x: 2186.0, y: 394.0),
    Skill(id: "longBody", name: "Uzun Gövde", branch: "Şans Dalı • Hazine & Ekonomi", icon: "📏", parent: "orchard", costs: [300, 800, 2000], desc: "Kuyruğunun her parçası için elma değerine %0,5 / %1 / %1,5 bonus gelir (en çok 60 parça).", x: 2186.0, y: 502.0),
    Skill(id: "hammer", name: "Taş Çekici", branch: Tree.BR_G, icon: "🔨", parent: "wallCushion", costs: [900], desc: "Taş Bahçe'de taşa çarpınca ölmez, taşı kırıp geçersin! Tur başına tek hakkın vardır (Hazırlık Çantası ile artar).", x: 850.8, y: 610.0),
    Skill(id: "stoneLoot", name: "Taş Ganimeti", branch: Tree.BR_G, icon: "⛏️", parent: "hammer", costs: [500, 1400, 3200], desc: "Kırdığın her taş 3 / 4 / 5 elma bırakır (kazanç bonuslarıyla artar).", x: 638.0, y: 718.0),
    Skill(id: "hammerRegen", name: "Yenilenen Çekiç", branch: Tree.BR_G, icon: "🧰", parent: "hammer", costs: [1200, 3000, 7000], desc: "Her 63 / 56 / 49 elmada 1 çekiç hakkı (Buz Gölü'nde paten, Volkan'da ısı kalkanı hakkı da) geri gelir (hak üst sınırını geçmez).", x: 730.0, y: 718.0),
    Skill(id: "gemVein", name: "Elmas Damarı", branch: Tree.BR_G, icon: "💎", parent: "stoneLoot", costs: [1800, 4500, 10000], desc: "Kırılan taştan %15 / %25 / %32 ihtimalle Elmas Elma çıkar.", x: 638.0, y: 826.0),
    Skill(id: "stoneBloom", name: "Taş Bahçe Bereketi", branch: Tree.BR_G, icon: "🪨", parent: "hammer", costs: [1200, 3200, 7500], desc: "Taş Bahçe'de elma çarpanı seviye başına +0.15 artar (×2.5 → ×2.95).", x: 822.0, y: 718.0),
    Skill(id: "quarry", name: "Taş Ocağı Temizliği", branch: Tree.BR_G, icon: "🧹", parent: "stoneBloom", costs: [3000, 8000], desc: "Taş Bahçe'de en fazla 2 / 4 taş daha az olur.", x: 822.0, y: 826.0),
    Skill(id: "skates", name: "Buz Pateni", branch: Tree.BR_H, icon: "⛸️", parent: "hammer", costs: [3000], desc: "Buz Gölü'nde buz üzerinde dönerken kaymazsın! Her dönüş 1 hak harcar (tur başına hak = Hazırlık Çantası kadar).", x: 1063.5, y: 718.0),
    Skill(id: "iceBloom", name: "Buz Bereketi", branch: Tree.BR_H, icon: "🧊", parent: "skates", costs: [4000, 10000, 24000], desc: "Buz Gölü'nde elma çarpanı seviye başına +0.2 artar.", x: 914.0, y: 826.0),
    Skill(id: "thaw", name: "Erime", branch: Tree.BR_H, icon: "💧", parent: "skates", costs: [3500, 9000], desc: "Buz Gölü'nde buzun yayılabileceği en geniş alan küçülür (seviye başına 8 kare daha az buz).", x: 1006.0, y: 826.0),
    Skill(id: "heatShield", name: "Isı Kalkanı", branch: Tree.BR_I, icon: "🛡️", parent: "skates", costs: [6000], desc: "Volkan'da kızgın lava basınca ölmezsin, kalkan harcanır! Tur başına hak = Hazırlık Çantası kadar (Yenilenen Çekiç ile yenilenir).", x: 1213.0, y: 826.0),
    Skill(id: "coolBlood", name: "Soğuk Kan", branch: Tree.BR_I, icon: "🥶", parent: "heatShield", costs: [7000, 18000], desc: "Lavın kızarmadan önceki uyarı süresi seviye başına 4 adım uzar.", x: 1098.0, y: 934.0),
    Skill(id: "magmaBloom", name: "Magma Bereketi", branch: Tree.BR_I, icon: "🌋", parent: "heatShield", costs: [9000, 24000, 55000], desc: "Volkan'da elma çarpanı seviye başına +0.3 artar.", x: 1190.0, y: 934.0),
    Skill(id: "riskTaker", name: "Cesaret", branch: Tree.BR_I, icon: "🎯", parent: "coolBlood", costs: [8000, 20000, 45000], desc: "Lavın hemen yanındaki elmalar seviye başına +%20 daha fazla kazandırır.", x: 1098.0, y: 1042.0),
    Skill(id: "lantern", name: "Fener", branch: Tree.BR_J, icon: "🏮", parent: "heatShield", costs: [9000, 22000, 50000], desc: "Karanlık Mağara'da yılanın etrafındaki görüş alanı seviye başına 1 kare genişler.", x: 1328.0, y: 934.0),
    Skill(id: "glowBug", name: "Ateş Böceği", branch: Tree.BR_J, icon: "✨", parent: "lantern", costs: [12000, 30000], desc: "Karanlıktaki uzak elmalar sönük bir parıltıyla görünür (1. seviye yakın, 2. seviye daha uzak).", x: 1282.0, y: 1042.0),
    Skill(id: "caveBloom", name: "Mağara Bereketi", branch: Tree.BR_J, icon: "💎", parent: "lantern", costs: [14000, 35000, 80000], desc: "Karanlık Mağara'da elma çarpanı seviye başına +0.3 artar.", x: 1374.0, y: 1042.0),
    Skill(id: "echo", name: "Yankı", branch: Tree.BR_J, icon: "🔔", parent: "glowBug", costs: [15000, 38000], desc: "Elma yedikten sonra kısa süre görüş alanı seviye başına +1,5 kare genişler.", x: 1282.0, y: 1150.0),
]

let glyphRaw: [String: String] = [
    "arrow": #"""
<path d="M4 12h13V5l11 11-11 11v-7H4z"/>
"""#,
    "shield": #"""
<path d="M16 3l11 4v8c0 7-5 11-11 14C10 26 5 22 5 15V7z"/>
"""#,
    "portal": #"""
<circle cx="16" cy="16" r="12"/><path fill="none" d="M16 9a7 7 0 11-7 7M16 14a2 2 0 11-2 2"/>
"""#,
    "ghost": #"""
<path d="M6 29V15a10 10 0 0120 0v14l-3.5-3-3 3-3.5-3-3.5 3-3-3z"/><circle cx="12" cy="15" r="2" fill="#231f20"/><circle cx="20" cy="15" r="2" fill="#231f20"/>
"""#,
    "flame": #"""
<path d="M16 3c1 6 9 9 9 18a9 9 0 01-18 0c0-4 2-6 4-8 0 3 2 4 3 4-1-5 0-10 2-14z"/>
"""#,
    "tooth": #"""
<path d="M7 5h18c1 8-1 12-3 22-2 0-3-6-6-6s-4 6-6 6C8 17 6 13 7 5z"/>
"""#,
    "burst": #"""
<path d="M16 2l3.5 9 9.5-3.5L24 16l7 6-9.5-.5L20 31l-4-8-4 8-2.5-9.5L1 22l7-6-5-8.5L12.5 11z"/>
"""#,
    "axe": #"""
<path d="M7 28L21 11" fill="none" stroke-width="4"/><path d="M17 4l11 9-7 3-6-6z"/>
"""#,
    "skull": #"""
<path d="M16 4C9 4 5 9 5 15c0 4 2 6 4 7v5h14v-5c2-1 4-3 4-7 0-6-4-11-11-11z"/><circle cx="12" cy="15" r="3" fill="#231f20"/><circle cx="20" cy="15" r="3" fill="#231f20"/><path fill="none" d="M13 27v-4M19 27v-4"/>
"""#,
    "bomb": #"""
<circle cx="14" cy="19" r="10"/><path fill="none" d="M21 11l4-4"/><path fill="#facc15" d="M26 2l1 3 3 1-3 1-1 3-1-3-3-1 3-1z"/>
"""#,
    "worm": #"""
<circle cx="8" cy="22" r="5"/><circle cx="16" cy="16" r="5.5"/><circle cx="24" cy="9" r="6"/><circle cx="25.5" cy="8" r="1.4" fill="#231f20"/>
"""#,
    "apple": #"""
<path d="M16 10C12 6 5 8 5 17c0 7 5 12 8 11 2-1 4-1 6 0 3 1 8-4 8-11 0-9-7-11-11-7z"/><path fill="none" d="M16 10c0-3 1-5 3-7"/><path fill="#4ade80" d="M19 5c3-3 7-2 8 0-3 3-6 2-8 0z"/>
"""#,
    "cherry": #"""
<circle cx="10" cy="23" r="6"/><circle cx="22" cy="21" r="6"/><path fill="none" d="M10 17c2-7 6-11 12-12M22 15V5"/>
"""#,
    "magnet": #"""
<path d="M5 4h8v13a3 3 0 006 0V4h8v13a11 11 0 01-22 0z"/><path fill="#fff" d="M5 4h8v5H5zM19 4h8v5h-8z"/>
"""#,
    "cloud": #"""
<path d="M9 20a6 6 0 010-12 8 8 0 0115-1 6 6 0 010 13z"/><path fill="none" d="M10 25v3M16 25v4M22 25v3"/>
"""#,
    "chain": #"""
<rect x="2" y="10" width="17" height="12" rx="6"/><rect x="13" y="10" width="17" height="12" rx="6"/>
"""#,
    "clock": #"""
<circle cx="16" cy="17" r="12"/><path fill="none" d="M16 10v7l5 3M13 3h6"/>
"""#,
    "crown": #"""
<path d="M4 25l2-15 7 7 3-11 3 11 7-7 2 15z"/>
"""#,
    "star": #"""
<path d="M16 3l4 9 10 1-7.5 6.5 2.3 9.7L16 24l-8.8 5.2 2.3-9.7L2 13l10-1z"/>
"""#,
    "gift": #"""
<rect x="4" y="12" width="24" height="16" rx="2"/><path fill="#ef4444" d="M4 12h24v5H4zM14 12h4v16h-4z"/><path fill="none" d="M16 12c-6-8-11-1-3 0M16 12c6-8 11-1 3 0"/>
"""#,
    "sprout": #"""
<path d="M16 29V14" fill="none"/><path d="M16 17C16 9 8 7 4 9c0 8 6 10 12 8z"/><path d="M16 14c0-6 6-9 12-8 0 7-5 9-12 8z"/>
"""#,
    "bolt": #"""
<path d="M19 2L6 18h8l-2 12 14-18h-8z"/>
"""#,
    "gear": #"""
<path fill="none" stroke-width="5" d="M16 3v4M16 25v4M3 16h4M25 16h4M7 7l3 3M22 22l3 3M25 7l-3 3M10 22l-3 3"/><circle cx="16" cy="16" r="9"/><circle cx="16" cy="16" r="3.5" fill="#fff"/>
"""#,
    "grid": #"""
<rect x="3" y="3" width="26" height="26" rx="3"/><path fill="none" d="M11.7 3v26M20.3 3v26M3 11.7h26M3 20.3h26"/>
"""#,
    "scissors": #"""
<circle cx="8" cy="24" r="4"/><circle cx="24" cy="24" r="4"/><path fill="none" d="M10 21L26 4M22 21L6 4"/>
"""#,
    "clover": #"""
<circle cx="11" cy="11" r="6.5"/><circle cx="21" cy="11" r="6.5"/><circle cx="11" cy="21" r="6.5"/><circle cx="21" cy="21" r="6.5"/><path fill="none" d="M16 16l-2 14"/>
"""#,
    "gem": #"""
<path d="M9 5h14l6 8-13 16L3 13z"/><path fill="none" d="M3 13h26M12 13l4 16 4-16M9 5l3 8M23 5l-3 8"/>
"""#,
    "moon": #"""
<path d="M22 4a13 13 0 100 24A10 10 0 0122 4z"/>
"""#,
    "bank": #"""
<path d="M3 12L16 4l13 8z"/><path fill="none" stroke-width="3" d="M7 15v10M13 15v10M19 15v10M25 15v10M3 28h26"/>
"""#,
    "tag": #"""
<path d="M3 16L16 3h12v12L15 28z"/><circle cx="22" cy="10" r="2.5" fill="#fff"/>
"""#,
    "tree": #"""
<path d="M14 20h4v9h-4z"/><circle cx="16" cy="12" r="9"/>
"""#,
    "robot": #"""
<rect x="5" y="9" width="22" height="16" rx="4"/><circle cx="12" cy="17" r="2.5" fill="#fff"/><circle cx="20" cy="17" r="2.5" fill="#fff"/><path fill="none" d="M16 9V4M12 25v3M20 25v3"/>
"""#,
    "bag": #"""
<path d="M8 12a8 8 0 0116 0v16H8z"/><path fill="none" d="M12 21h8"/>
"""#,
    "basket": #"""
<path d="M4 13h24l-3 15H7z"/><path fill="none" d="M9 13l5-9M23 13l-5-9M12 19v5M20 19v5"/>
"""#,
    "trophy": #"""
<path d="M9 4h14v8a7 7 0 01-14 0z"/><path fill="none" d="M9 7H4c0 6 3 8 6 8M23 7h5c0 6-3 8-6 8M16 19v6M10 28h12"/>
"""#,
    "pause": #"""
<rect x="7" y="5" width="6" height="22" rx="2"/><rect x="19" y="5" width="6" height="22" rx="2"/>
"""#,
    "play": #"""
<path d="M8 4l20 12L8 28z"/>
"""#,
    "speaker": #"""
<path d="M4 12h6l8-7v22l-8-7H4z"/><path fill="none" d="M22 11c3 3 3 7 0 10M25 7c6 5 6 13 0 18"/>
"""#,
    "speakerOff": #"""
<path d="M4 12h6l8-7v22l-8-7H4z"/><path fill="none" d="M22 12l7 8M29 12l-7 8"/>
"""#,
    "trash": #"""
<path d="M6 9h20l-2 20H8z"/><path fill="none" d="M4 9h24M12 9V4h8v5M13 14v10M19 14v10"/>
"""#,
    "target": #"""
<circle cx="16" cy="16" r="12"/><circle cx="16" cy="16" r="7" fill="#fff"/><circle cx="16" cy="16" r="2.5" fill="#ef4444"/>
"""#,
    "move": #"""
<path fill="none" d="M16 3v26M3 16h26M16 3l-4 4M16 3l4 4M16 29l-4-4M16 29l4-4M3 16l4-4M3 16l4 4M29 16l-4-4M29 16l-4 4"/>
"""#,
    "turtle": #"""
<path d="M5 22c0-8 5-13 11-13s11 5 11 13z"/><path fill="none" d="M11 22l2-8M21 22l-2-8M16 9v13M8 22v5M22 22v5" stroke-width="2"/><circle cx="28" cy="18" r="3"/><circle cx="29" cy="17" r="0.9" fill="#231f20" stroke="none"/>
"""#,
    "snake": #"""
<rect x="3" y="5" width="26" height="20" rx="9"/><circle cx="10" cy="13" r="5" fill="#fff"/><circle cx="22" cy="13" r="5" fill="#fff"/><circle cx="11" cy="14" r="2" fill="#231f20"/><circle cx="21" cy="14" r="2" fill="#231f20"/><path fill="none" stroke="#ef4444" d="M16 25v4M16 29l-2.5 2.5M16 29l2.5 2.5"/>
"""#,
    "rabbit": #"""
<path d="M10 14C8 5 9 2 11 2s4 5 4 12zM17 14c0-9 1-12 3-12s3 3 2 12z"/><circle cx="16" cy="20" r="9"/><circle cx="12.5" cy="19" r="1.6" fill="#231f20" stroke="none"/><circle cx="19.5" cy="19" r="1.6" fill="#231f20" stroke="none"/><path fill="none" d="M14 23.5q2 1.5 4 0"/>
"""#,
    "lock": #"""
<rect x="6" y="14" width="20" height="15" rx="3"/><path fill="none" d="M10 14V9a6 6 0 0112 0v5"/>
"""#,
    "vibrate": #"""
<rect x="9" y="4" width="14" height="24" rx="3"/><path fill="none" d="M3 10v12M29 10v12M6 13v6M26 13v6"/>
"""#,
    "vibrateOff": #"""
<rect x="9" y="4" width="14" height="24" rx="3"/><path fill="none" d="M3 10v12M29 10v12M6 13v6M26 13v6"/><path fill="none" stroke="#ef4444" stroke-width="3.5" d="M4 4l24 24"/>
"""#,
]

let skillIcons: [String: IconDef] = [
    "hammer": IconDef("axe", "#9ca3af", "", 0.0),
    "stoneLoot": IconDef("bag", "#fbbf24", "", 0.0),
    "hammerRegen": IconDef("gear", "#9ca3af", "+", 0.0),
    "gemVein": IconDef("gem", "#22d3ee", "", 0.0),
    "stoneBloom": IconDef("sprout", "#a8a29e", "", 0.0),
    "quarry": IconDef("burst", "#d6d3d1", "", 0.0),
    "skates": IconDef("bolt", "#bae6fd", "", 0.0),
    "iceBloom": IconDef("sprout", "#7dd3fc", "", 0.0),
    "thaw": IconDef("cloud", "#7dd3fc", "", 0.0),
    "heatShield": IconDef("shield", "#fb923c", "", 0.0),
    "coolBlood": IconDef("clock", "#7dd3fc", "", 0.0),
    "magmaBloom": IconDef("sprout", "#f97316", "", 0.0),
    "riskTaker": IconDef("target", "#fb923c", "", 0.0),
    "lantern": IconDef("moon", "#fde68a", "", 0.0),
    "glowBug": IconDef("star", "#bef264", "", 0.0),
    "caveBloom": IconDef("sprout", "#a78bfa", "", 0.0),
    "echo": IconDef("burst", "#a78bfa", "", 0.0),
    "right": IconDef("arrow", "#4ade80", "", 0.0),
    "down": IconDef("arrow", "#4ade80", "", 90.0),
    "up": IconDef("arrow", "#4ade80", "", 270.0),
    "left": IconDef("arrow", "#4ade80", "", 180.0),
    "wallCushion": IconDef("shield", "#60a5fa", "", 0.0),
    "shockCushion": IconDef("shield", "#facc15", "!", 0.0),
    "startKit": IconDef("bag", "#fb923c", "+", 0.0),
    "wallWrap": IconDef("portal", "#a78bfa", "", 0.0),
    "portalLoot": IconDef("portal", "#fbbf24", "$", 0.0),
    "ghostTail": IconDef("ghost", "#e9d5ff", "", 0.0),
    "ghostFeast": IconDef("ghost", "#fca5a5", "+", 0.0),
    "cushionRegen": IconDef("shield", "#86efac", "↻", 0.0),
    "portalRegen": IconDef("portal", "#86efac", "↻", 0.0),
    "phoenix": IconDef("flame", "#fb923c", "", 0.0),
    "sharpTeeth": IconDef("tooth", "#ffffff", "", 0.0),
    "critBite": IconDef("burst", "#fb923c", "", 0.0),
    "executioner": IconDef("axe", "#d6d3d1", "", 0.0),
    "venom": IconDef("skull", "#bef264", "", 0.0),
    "explosive": IconDef("bomb", "#9ca3af", "", 0.0),
    "bodyBite": IconDef("worm", "#4ade80", "", 0.0),
    "softApples": IconDef("apple", "#fdba74", "↓", 0.0),
    "moreApples": IconDef("apple", "#86efac", "+", 0.0),
    "doubleTaste": IconDef("cherry", "#ef4444", "", 0.0),
    "splitApple": IconDef("apple", "#ef4444", "×2", 0.0),
    "appleValue": IconDef("apple", "#ef4444", "↑", 0.0),
    "goldenApple": IconDef("apple", "#facc15", "★", 0.0),
    "magnet": IconDef("magnet", "#ef4444", "", 0.0),
    "magnetPower": IconDef("magnet", "#60a5fa", "+", 0.0),
    "goldenMagnet": IconDef("magnet", "#facc15", "★", 0.0),
    "appleRain": IconDef("cloud", "#7dd3fc", "", 0.0),
    "comboChain": IconDef("chain", "#f9a8d4", "", 0.0),
    "comboSaver": IconDef("clock", "#fde68a", "+", 0.0),
    "goldenValue": IconDef("crown", "#facc15", "", 0.0),
    "goldRush": IconDef("star", "#facc15", "×2", 0.0),
    "consolation": IconDef("gift", "#f9a8d4", "", 0.0),
    "globalBoost": IconDef("sprout", "#4ade80", "↑", 0.0),
    "lightning": IconDef("bolt", "#fde047", "", 0.0),
    "chainLightning": IconDef("bolt", "#7dd3fc", "×3", 0.0),
    "lightningBounty": IconDef("bolt", "#facc15", "$", 0.0),
    "stormCharge": IconDef("bolt", "#fb923c", "★", 0.0),
    "speedGear": IconDef("gear", "#94a3b8", "", 0.0),
    "shortTail": IconDef("worm", "#fde047", "↓", 0.0),
    "wideField": IconDef("grid", "#86efac", "", 0.0),
    "tailTrim": IconDef("scissors", "#fca5a5", "", 0.0),
    "slowMo": IconDef("clock", "#bae6fd", "↓", 0.0),
    "luckyClover": IconDef("clover", "#4ade80", "", 0.0),
    "gemApple": IconDef("gem", "#22d3ee", "", 0.0),
    "harvestMoon": IconDef("moon", "#fde68a", "", 0.0),
    "interest": IconDef("bank", "#fcd34d", "", 0.0),
    "discount": IconDef("tag", "#fca5a5", "", 0.0),
    "orchard": IconDef("tree", "#4ade80", "", 0.0),
    "longBody": IconDef("worm", "#a78bfa", "+", 0.0),
]

let emojiIcons: [String: IconDef] = [
    "🍎": IconDef("apple", "#ef4444", "", 0.0),
    "🧺": IconDef("basket", "#fcd34d", "", 0.0),
    "🏆": IconDef("trophy", "#facc15", "", 0.0),
    "🛡": IconDef("shield", "#60a5fa", "", 0.0),
    "🌀": IconDef("portal", "#a78bfa", "", 0.0),
    "👻": IconDef("ghost", "#e9d5ff", "", 0.0),
    "🔥": IconDef("flame", "#fb923c", "", 0.0),
    "⏸": IconDef("pause", "#60a5fa", "", 0.0),
    "▶": IconDef("play", "#22c55e", "", 0.0),
    "🔊": IconDef("speaker", "#60a5fa", "", 0.0),
    "🔇": IconDef("speakerOff", "#9ca3af", "", 0.0),
    "🗑": IconDef("trash", "#e5e7eb", "", 0.0),
    "🌳": IconDef("tree", "#4ade80", "", 0.0),
    "🎯": IconDef("target", "#f87171", "", 0.0),
    "🖐": IconDef("move", "#fff8e7", "", 0.0),
    "🐢": IconDef("turtle", "#4ade80", "", 0.0),
    "🐍": IconDef("snake", "#4ade80", "", 0.0),
    "🐇": IconDef("rabbit", "#f5f5f4", "", 0.0),
    "⚡": IconDef("bolt", "#fde047", "", 0.0),
    "🔒": IconDef("lock", "#fbbf24", "", 0.0),
    "✨": IconDef("star", "#fde047", "", 0.0),
    "🌱": IconDef("sprout", "#86efac", "", 0.0),
    "🔨": IconDef("axe", "#d6d3d1", "", 0.0),
    "⛸": IconDef("bolt", "#bae6fd", "", 0.0),
    "⬆": IconDef("arrow", "#4ade80", "", 270.0),
    "📳": IconDef("vibrate", "#fde68a", "", 0.0),
    "📴": IconDef("vibrateOff", "#d6d3d1", "", 0.0),
]

