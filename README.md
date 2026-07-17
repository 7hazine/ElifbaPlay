# ElifbaPlay

Çocuklara **Elifba** ve Kuran okumayı öğreten, oyunlaştırılmış Flutter EduTech uygulaması.

Odak: harf / hareke tanıma, sure ve hadis yolları, din bilgisi; **şiddet yok**, ceza yerine nazik yeniden deneme ve dersle can kazanma.

---

## Hızlı başlangıç (web-first)

Windows’ta Flutter genelde `C:\flutter\bin` altındadır; PATH’e ekleyin veya `run_chrome.bat` kullanın.

```bash
cd C:\Users\LENOVO\ElifbaPlay
set PATH=C:\flutter\bin;%PATH%
flutter pub get
flutter run -d chrome --web-port=5173
```

veya:

```bash
run_chrome.bat
```

Alternatif (headless / uzak):

```bash
flutter run -d web-server --web-port=5173
```

> **Windows masaüstü:** Plugin symlink için [Developer Mode](ms-settings:developers) kapalıysa `windows` klasörü `windows_disabled` olarak tutulabilir. Web (Chrome) için Developer Mode gerekmez. Masaüstü build için Developer Mode’u açıp klasörü tekrar `windows` yapın.

### Android APK

`android/` platform klasörü projede mevcut. APK için Android SDK gerekir:

1. [Android Studio](https://developer.android.com/studio) kurun (SDK + platform-tools).
2. Gerekirse: `flutter config --android-sdk <SDK_YOLU>`
3. `flutter doctor --android-licenses` ile lisansları kabul edin.
4. `flutter build apk` → çıktı: `build/app/outputs/flutter-apk/app-release.apk`
5. Cihaz bağlıysa: `flutter devices` + `flutter install`

SDK yoksa `flutter build apk` başarısız olur; web ile devam edilebilir.

### Ebeveyn paneli

Profil → sağ üstte soluk **Ebeveyn** → 4 haneli PIN (ilk kurulumda `1234`; ayarlardan değiştirin). Günlük oyun süresi tavanı, ses açık/kapalı, çocuk ilerleme özeti.

### Günlük görev

Her gün 3 görev: 1 hadis dersi, 1 oyun oturumu, 1 namaz adımı **veya** sure ezber. Oyunlar hub ve Profil üstünde kart. Hepsi bitince bonus XP + can (3★ eşdeğeri).

### Sure ezber

Din Bilgisi → **Sure Ezber** veya Sure Yolculuğu üstündeki ezber kartı. Ayeti parçalara böl → ezberle → eksik parça / sıralama quiz.

---

## Uygulama kabuğu

Alt navigasyon (`lib/screens/shell/app_shell.dart`):

| Sekme | İçerik |
|-------|--------|
| **Oyunlar** | Mini oyun hub’ı (açılış ana sayfası) |
| **Öğren** | Elifba ders yolu + sure yolu + harf listesi |
| **Din Bilgisi** | Hadis · Namaz · Dinimi Öğreniyorum |
| **Profil** | Seri (streak), XP/seviye/yıldız, rozetler |

Üst HUD: can (kalp), kalan oyun süresi (dk), seviye, yıldız.

---

## Özellikler

| Alan | Açıklama |
|------|----------|
| **28 harf** | İnce / Kalın / Özel (Ra) — `LetterDatabase` |
| **Dinamik Ra** | Esre → ince; Üstün/Ötre → kalın (`letter_controller`) |
| **Öğrenme yolu** | Duolingo tarzı ünite + zigzag ders düğümleri (`LearnPathScreen`) |
| **Sure yolu** | Ayet dersleri + tekrar düğümü, TTS ile Arapça dinletme |
| **Hadis yolu** | Hadis Bahçesi — yol / ezber / tekrar |
| **Namaz** | Dualar, nasıl kılınır, sıralama |
| **Dinimi** | 5 şart, 6 iman, temel adap |
| **Enerji / can** | Günlük ~60 dk (+ dersle bonus); 5 can; can bitince dersle +1 |
| **Streak** | Günlük seri; profilde rekor |
| **Rozetler** | Katalog + ilerleme (`badge_controller`) |
| **Skor** | SCORE · BEST · COMBO · seviye · toplam XP · yıldız |
| **Ses** | Fon + ducking; harfler asset WAV first, TTS fallback |
| **Ebeveyn** | PIN kapısı · süre tavanı · ses · ilerleme özeti |
| **Günlük görev** | 3 görev / gün · XP + tamamlanınca can |
| **Sure ezber** | Parçala → ezberle → birleştir quiz |
| **Kalıcılık** | `shared_preferences` |

---

## Oyun hub’ı

Hub’da listelenen mini oyunlar (`games_hub_screen.dart` — şu an **16** oyun). Block Blast hub’dan çıkarılmıştır (klasör kodda kalabilir).

| Oyun | Ne öğretir? |
|------|-------------|
| **Köstebek Harf** | Hızlı harf tanıma (öne çıkan) |
| **Harf Uçuşu** | Zamanlama / boşluktan geçiş |
| **Harf Eşle** | 3’lü eşleştirme + combo |
| **Balon Avı** | Hedef harfi bul |
| **Harf Treni** | Eksik harfi tamamla |
| **Şanslı Çark** | Çevir, bil, bonus |
| **Meyve Sepeti** | Hareke → doğru sepet |
| **Harf Sırala** | İnce / kalın ayrımı |
| **Hece Ustası** | Harf + hareke hecesi |
| **Ra Rush** | Dinamik Ra kuralı |
| **Echo Zinciri** | İşitsel bellek |
| **Hazine Haritası** | Gizli harfi dinleyerek bul |
| **Hareke Hedef** | Hareke ayırt etme |
| **Hafıza** | Harf çifti eşleştir |
| **Ses Balonu** | Duyulan harfi seç |
| **Yıldız Yolu** | Sıralı harf keşfi |

Bazı oyunlarda yumuşak “bitti” / can kaybı vardır; reklam yok — can ders bitirerek yenilenir.

---

## Skor ve enerji

- Oyun oturumunda **Score / Best / Combo** HUD
- Combo: ardışık doğru → puan çarpanı
- **Best**: oyun bazlı rekor (`SharedPreferences`)
- **Toplam XP** → her 500 XP’de seviye
- **Enerji:** günlük süre + ders bonusları; **5 can**

---

## Dinamik Ra

| Hareke | Sonuç | Ses |
|--------|--------|-----|
| Esre | İnce (mavi) | `ra_ince.wav` |
| Üstün / Ötre | Kalın (turuncu) | `ra_kalin.wav` |
| Cezm / Şedde | Nötr | `ra.wav` |

Kod: `lib/controllers/letter_controller.dart`

---

## Mimari

```
lib/
├── main.dart                 # ProviderScope + AudioService
├── models/                   # Letter, Vowel, Lesson, Hadith, …
├── data/                     # letter / lesson / surah / hadith / prayer / badge
├── controllers/              # Riverpod StateNotifier
│   ├── letter_controller     # Dinamik Ra
│   ├── score_controller      # XP, best, combo, seviye
│   ├── energy_controller     # Can + süre
│   ├── learn_controller      # Ders kilidi / yıldız
│   ├── surah_controller
│   ├── hadith_controller
│   ├── streak_controller
│   ├── badge_controller
│   └── progress_controller
├── services/
│   ├── audio_service.dart    # Fon + ducking + TTS
│   └── letter_speech_map.dart
├── core/theme/               # Renkler, Noto Naskh Arabic, oyun paleti
├── widgets/                  # ScoreHud, Mascot, SoftCard, …
└── screens/
    ├── shell/                # 4 sekmeli kabuk + HUD
    ├── games/                # Mini oyunlar + hub
    ├── learn/                # Elifba yolu + ders
    ├── home/                 # Harf sekmeleri
    ├── letter_detail/
    ├── surah/
    ├── hadith/
    ├── din/                  # Din bilgisi hub, namaz, dinimi
    └── profile/              # Profil + rozetler
```

**State:** `flutter_riverpod` (`StateNotifier`)  
**Ses:** `audioplayers` + `flutter_tts`  
**Oyun motoru (seçili):** `flame` (ör. Flappy tarzı)  
**Font:** Google Fonts (Nunito + Noto Naskh Arabic)  
**Kalıcılık:** `shared_preferences`

---

## Ses varlıkları

`assets/audio/` altına yerleştirin. Sentez üretimi: `dart run tool/gen_audio.dart`

| Dosya | Açıklama |
|-------|----------|
| `background_loop.wav` | Fon döngüsü |
| `letters/*.wav` | 28 harf + `ra_ince` / `ra_kalin` (kısa ayırt edilebilir motif; stüdyo kaydı ile değiştirilebilir) |
| `sfx/*.wav` | success, soft_tap, reward, surah_snippet, … |

> Harf sesleri: önce asset WAV, yoksa `flutter_tts` (Arapça). Sure dersleri TTS / snippet kullanır.

---

## Çalıştırma seçenekleri

```bash
# Chrome (önerilen — Developer Mode gerekmez)
flutter run -d chrome --web-port=5173

# Web server
flutter run -d web-server --web-port=5173

# Android
flutter run -d android

# Windows (Developer Mode + windows klasörü aktif olmalı)
flutter run -d windows
```

Yardımcı betikler: `run_chrome.bat`, `setup.bat` (ilk `flutter create` / pub get).

---

## Test

```bash
flutter test
```

Dinamik Ra: `test/letter_controller_test.dart`

---

## Tasarım ilkeleri

1. Aynı anda 28 harfi boğmayın — sekmeli / ünitelere bölünmüş yollar
2. Yanlışta ağır ceza yok — nazik yeniden deneme; can dersle yenilenir
3. Şiddet yok; rekabet değil keşif ve alışkanlık (streak / rozet)
4. Öğrenme ekranları pastel; oyun hub’ı daha canlı
5. Web-first geliştirme (Windows symlink kısıtına karşı)

---

## Teknoloji

- Flutter / Dart (`sdk: >=3.3.0 <4.0.0` — `pubspec.yaml`)
- `flutter_riverpod`
- `audioplayers`, `flutter_tts`
- `shared_preferences`
- `google_fonts`, `confetti`
- `flame` (seçili oyunlar)
- `uuid`

---

## Lisans / kullanım

Eğitim amaçlı proje. Ses ve görselleri kendi stüdyo kayıtlarınızla değiştirin.
