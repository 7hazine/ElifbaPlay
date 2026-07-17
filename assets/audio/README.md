# ElifbaPlay ses varlıkları

Bu klasöre stüdyo kayıtlı sesleri yerleştirin. Yer tutucu WAV’lar için:

```bash
dart run tool/gen_audio.dart
```

## Gerekli dosyalar

### Fon müziği
- `background_loop.wav` — düşük frekanslı, sakin döngü

### Harf sesleri (`letters/`)
- `elif.wav` … `ye.wav` — 28 harf
- `ra_ince.wav` — Ra + Esre
- `ra_kalin.wav` — Ra + Üstün / Ötre
- `ra.wav` — nötr Ra

### Efektler (`sfx/`)
- `success.wav`
- `soft_tap.wav`
- `reward.wav`
- `surah_snippet.wav` — kısa, sakin sure dinletisi (ödül)

> `AudioService.playLetterWithDuck`: önce asset WAV, yoksa Arapça TTS.
> Gerçek hafız kaydı yoksa gen_audio motifleri ayırt edilebilir yer tutucudur.
