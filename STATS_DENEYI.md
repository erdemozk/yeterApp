# StatsHeader Sorunu — Kök Neden, Keychain Deneyi ve Test Planı

> Bu dosya 2026-08-15'te yapılan araştırmanın ve kurulan deneyin kaydıdır.
> Test sonucunu en alttaki "Test Sonucu" bölümüne işle; Claude'a tekrar anlatmana gerek kalmaz.

## Sorun

StatsHeader'daki engellenen mesaj sayaçları (`blockedTotal`, `blockedByKeyword`, `blockedByML`)
gerçek cihazda **her zaman 0** — oysa SMS filtreleme sorunsuz çalışıyor.

## Kök neden (kesinleşti — kod hatası DEĞİL)

iOS, Message Filter extension'larına App Group container'ına **salt-okunur** erişim verir.
Gizlilik gerekçesiyle bilinçli bir OS kısıtıdır: extension her SMS'in içeriğini gördüğü için,
Apple onun containing app'e (veya başka yere) veri yazabilmesini engeller.

- Okuma serbest → `words`/`allowWords` okunur, filtreleme bu yüzden çalışıyor. ✅
- Yazma sessizce düşer → `recordBlock()`'un `UserDefaults.set(...)` çağrıları cihazda hiçbir yere
  yazılmaz, hata da dönmez. ❌
- **Simülatörde kısıt uygulanmaz** → geliştirmede "çalışıyor" görünmesi bundandı.

Apple Frameworks Engineer'ın resmi teyidi ([forums/thread/97953](https://developer.apple.com/forums/thread/97953)):
> "Also for privacy reasons, your app extension can't write data to containers shared with the containing app."

### Elenen alternatifler (tekrar araştırmaya gerek yok)

| Yol | Neden olmaz |
|---|---|
| `deferQueryRequestToNetwork` + localhost/sahte sunucu | İsteği extension değil **sistem** yapar; Associated Domain (`messagefilter:alan.com`) + Apple CDN'in doğruladığı AASA şart. localhost/IP associated domain olamaz; DNS'i 127.0.0.1'e çevrilen alan adını Apple CDN doğrulayamaz; SMS anında cihazda dinleyen sunucu da olamaz (app suspend). Üstelik POST gövdesi mesajın kendisidir → motto ihlali. |
| Gerçek sunucu ile sayım | Tek ağ yolu bu olduğundan **her mesajı** sunucuya göndermek gerekir. Gizlilik + altyapı maliyeti. İstenmiyor. |
| Darwin notification | Payload yok, kuyruklanmaz; SMS geldiğinde app çalışmıyor → sinyal kaybolur. |
| OSLog → app okur | iOS'ta `OSLogStore` yalnızca kendi process'inin loglarını okur. |
| Local notification / badge / WidgetKit reload | Filter sandbox'ında bu API'ler yok. |
| Pasteboard, XPC, mach port, iCloud KVS/CloudKit | Sandbox'ta kapalı ve/veya veri cihazdan çıkar. |
| iOS 26 yeni API | Yok — Apple kendi spam algılamasını Mesajlar'a ekledi, 3. partilere istatistik kanalı açmadı. |

## Deney: ortak Keychain (şu an kodda)

Keychain, container değil `securityd` üzerinden çalışır — filter sandbox'ının SecItem **yazmasına**
izin verip vermediği belgelenmemiş. Tek denenmemiş kapı buydu; kod hazır ve derleniyor.

### Kod nerede (2026-12-26 itibarıyla)

Sayaç kodu tek dosyada: **`ios/Shared/BlockCounters.swift`** (extension ve uygulama aynı dosyayı derler).
- `record(_:)` extension'da her engellemede çağrılır: önce keychain'e, simülatör yedeği olarak
  UserDefaults'a yazar ve `Yeter keychain counter write status: %d` satırını loglar.
- Keychain okunamazsa yazmaz (eskiden sayaç 1'e dönerdi) ve `Yeter keychain counter read failed`
  satırını loglar.
- `read()` ikisinden toplamı büyük olanı döner, `reset()` ikisini de siler.

**Keychain item:** `kSecClassGenericPassword`, service `com.ozkokdev.yeter.stats`, account `blockCounters`,
`kSecAttrAccessGroup = group.com.ozkokdev.yeter.appgroup` (App Group ID, iOS'ta keychain access group
olarak da geçer → ek entitlement gerekmedi), `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly`.

**Arayüz artık sonuca bağlı değil:** sayaç 0 ise "bilinmiyor" kabul edilir ve kart engelli kelime
sayısını gösterir; sayaç çalışırsa engellenen mesaj sayısına kendiliğinden döner.

## Test prosedürü

1. Uygulamayı telefona yeniden yükle (Xcode'dan cihaz seçip Run, ya da `npm run ios -- --device`).
2. Ayarlar → Mesajlar → Bilinmeyen ve Önemsiz → **Yeter** hâlâ seçili mi kontrol et.
3. **Rehberde kayıtlı olmayan** bir numaradan, engel listesindeki bir kelimeyi içeren
   **gerçek SMS** gönder(t) — yeşil balon, iMessage değil.
4. Mesaj Önemsiz'e düşsün → Yeter'i aç.

### Sonuç okuma

- **Kart "spam engellendi" gösteriyor** → deney başarılı. Keychain yolu kalıcılaştırılır
  (UserDefaults sayaç yazmaları ölü kod olarak temizlenebilir, CLAUDE.md güncellenir).
- **Kart hâlâ "engelli kelime" gösteriyor** → teşhis: telefonu Mac'e bağla → **Console.app** → cihazı seç → arama: `Yeter keychain`
  → spam SMS'i tekrar gönder → şu satırdaki status koduna bak:
  - `0` = yazma başarılı ama okuma tarafında sorun var → status'u Claude'a söyle.
  - `-34018` (errSecMissingEntitlement) / `-25291` (errSecNotAvailable) / başka negatif kod =
    sandbox keychain'i de engelliyor → **Plan B**.

## Plan B (deney başarısız olursa)

Cihaz-içi "engellenen mesaj sayısı" Apple tasarımı gereği imkânsız kabul edilir; StatsHeader
**bilinebilir gerçek metriklere** çevrilir:

1. **ReportExtension** kodda tamamlandı: artık uygulamaya gömülüyor ve Done butonunu açıyor (önceden ikisi de
   eksikti). Cihazda App Group'a yazabildiği **hâlâ doğrulanmadı**: Ayarlar → Telefon → SMS/Arama bildirme
   bölümünden Yeter'i aç, bir mesajı bildir, uygulamada "Mesaj test et" ekranındaki sayının arttığına bak.
2. Kartın liste metriklerine dönmesi yapıldı.
3. Deney başarısız olursa keychain kodu ve sayaç arayüzü tamamen kaldırılır.

## Test Sonucu (testten sonra doldur)

- [ ] StatsHeader cihazda arttı mı: **?**
- [ ] Console'daki `Yeter keychain counter write status` kodu: **?**
