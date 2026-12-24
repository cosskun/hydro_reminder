# İçsene / Go Sip — Mağaza Yayın Rehberi (Google Play & App Store)

Bu dosya, **Google Play Console** ve **App Store Connect** mağaza formlarını doğrudan kopyala-yapıştır yaparak doldurabilmen için hazırlanmıştır.

---

## 1. Temel Kimlik Bilgileri

| Alan | Değer |
| :--- | :--- |
| **Paket / Bundle ID** | `com.cosskun.icsene` |
| **Sürüm** | `1.0.0` (Build `52`) |
| **Türkçe Mağaza Adı** | `İçsene: Su Hatırlatıcı` |
| **İngilizce Mağaza Adı** | `Go Sip: Water Reminder` |
| **Gizlilik Politikası URL** | `https://cosskun.github.io/hydro_reminder/privacy.html` |
| **Destek / İletişim E-posta** | `furkanc28@gmail.com` |
| **Apple ID (App Store)** | `6850694895` |

---

## 2. Türkçe Mağaza Metinleri (TR)

### Kısa Açıklama (Google Play — maks. 80 karakter)
```text
Akıllı su hatırlatıcı, sevimli maskotlar ve ana ekran widget'larıyla su iç!
```

### Alt Başlık / Subtitle (App Store — maks. 30 karakter)
```text
Su Takibi ve Hatırlatıcı
```

### Uzun Açıklama (Google Play & App Store)
```text
Gün içinde su içmeyi unutuyor musun? İçsene, günlük su hedefini kişiselleştiren, zamanında hatırlatan ve sevimli maskotlarla hidrasyon alışkanlığını eğlenceli hale getiren modern su takip uygulamasıdır.

ÖNE ÇIKAN ÖZELLİKLER
• Kişiselleştirilmiş Günlük Hedef: Yaş, boy, kilo ve aktivite düzeyine göre günlük su tüketim hedefini saniyeler içinde hesapla veya istediğin gibi özelleştir.
• Akıllı Su Hatırlatıcıları: Kendi programına göre alarmlar ve sessiz saatler (uyku modu) ayarla, özel bildirim sesleri seç.
• Tek Dokunuşla Su Ekleme: Bardak, şişe veya kendi belirlediğin miktarları tek tıkla kaydet; yanlış eklediysen anında geri al.
• Sevimli Maskotlar ve Seriler: Su içtikçe günün saatine ve su seviyene göre değişen maskotlarla motivasyonunu yüksek tut, günlük serini koru.
• Ana Ekran Araç Takımları (Widget): Uygulamayı açmadan ana ekrandan günlük su ilerlemeni takip et ve hızlıca su ekle.
• Detaylı İstatistikler: Günlük, haftalık ve aylık su tüketim grafiklerinle alışkanlığını gözlemle.
• Sağlık Uygulaması Desteği (İsteğe Bağlı): İçtiğin su miktarlarını isteğine bağlı olarak Apple Sağlık veya Google Health Connect'e tek yönlü olarak kaydet.
• Gizlilik Odaklı: Hesap oluşturma zorunluluğu yok; verilerin yalnızca kendi cihazında saklanır.

NOT: İçsene genel sağlıklı yaşam ve alışkanlık takibi amaçlıdır; tıbbi tavsiye, tanı veya tedavi yerine geçmez.
```

### Anahtar Kelimeler (App Store — maks. 100 karakter)
```text
su hatırlatıcı,su içme,su takibi,hidrasyon,su alarmı,günlük su,sağlık,alışkanlık,widget,içsene
```

---

## 3. İngilizce Mağaza Metinleri (EN)

### Short Description (Google Play — max 80 chars)
```text
Smart water reminder with cute mascots, streaks & home screen widgets!
```

### Subtitle (App Store — max 30 chars)
```text
Daily Hydration Tracker
```

### Full Description (Google Play & App Store)
```text
Keep forgetting to drink enough water? Go Sip is a modern hydration tracker that personalizes your daily water goal, reminds you right on time, and turns drinking water into a fun daily habit with adorable mascots.

KEY FEATURES
• Personalized Daily Goal: Estimate your daily hydration target based on your profile and activity level, or customize it anytime.
• Smart Reminders: Schedule custom water reminders with quiet hours and selectable notification sounds.
• One-Tap Logging: Log glasses, bottles, or custom amounts in a single tap with instant undo.
• Cute Mascots & Streaks: Stay motivated with mascots that react to your hydration progress and keep your daily streak alive.
• Home Screen Widgets: Track your daily progress and log water straight from your home screen.
• Clear Statistics: Review your daily, weekly, and monthly hydration trends at a glance.
• Optional Health Sync: Optionally write your logged water intake to Apple Health or Google Health Connect (write-only).
• Privacy First: No account required — your hydration data stays on your device.

NOTE: Go Sip is intended for general wellness and habit tracking only and is not a substitute for professional medical advice, diagnosis, or treatment.
```

### Keywords (App Store — max 100 chars)
```text
water reminder,hydration tracker,drink water,water alarm,daily water,health,habit,widget,go sip
```

---

## 4. Mağaza Form Cevapları (Data Safety / App Privacy / Beyanlar)

### Veri Güvenliği (Google Play Data Safety & App Store App Privacy)
- **Kullanıcı verisi topluyor veya paylaşıyor musunuz?** → **Hayır (No)** (Veriler yalnızca cihaz içinde `SharedPreferences` ile yerel saklanır; sunucuya gönderilmez, üçüncü taraflarla paylaşılmaz, reklam/takip SDK'sı yoktur).
- **Apple Health / Google Health Connect:** Yalnızca kullanıcı isterse ve izin verirse **yazma (write-only)** olarak su miktarı aktarılır; okuma yapılmaz.

### Sağlık Uygulamaları Beyanı (Google Play — Health Apps)
- **Seçilecek kategori:** `Activity and fitness` / `Nutrition and weight management` (Genel sağlıklı yaşam & su tüketimi takibi).
- **Tıbbi cihaz mı / tıbbi teşhis var mı?** → **Hayır.**
- **Health Connect izin gerekçesi (`WRITE_HYDRATION`):** *"Allows users to optionally save their logged daily water intake to Google Health Connect. The app only writes hydration records and never reads health data."*

### Hassas İzin Beyanı (`SCHEDULE_EXACT_ALARM` — Google Play)
- **Kullanım gerekçesi:** *"Go Sip schedules user-configured hydration reminder alarms at exact times chosen by the user so water reminders arrive on time."*

### Yaş Derecelendirmesi
- **App Store:** `4+` (Tüm sorularda "Yok / None")
- **Google Play (IARC):** `PEGI 3` / `Everyone` (Şiddet, kumar, kullanıcı etkileşimi, reklam, konum paylaşımı: **Hayır**)

---

## 5. Hazır Görsel ve Paket Dosyaları

- **İmzalı Google Play Paketi (`.aab`):** `build/app/outputs/bundle/release/app-release.aab`
- **Google Play 512×512 İkon:** `store_assets/play_store_icon_512x512.png`
- **Google Play 1024×500 Özellik Grafiği:** `store_assets/play_store_feature_graphic_1024x500.png`
- **Android İmza Anahtarı (YEDEKLE!):**
  - `android/app/upload-keystore.jks`
  - `android/key.properties`
  - *(Bu iki dosya güvenlik nedeniyle GitHub'a yüklenmez! Google Drive / harici diske mutlaka yedekle.)*
