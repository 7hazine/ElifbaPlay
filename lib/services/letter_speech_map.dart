/// Harf ses dosyası adlarını Arapça telaffuz metnine eşler (TTS için).
///
/// Ses dosyası bulunamadığında tarayıcı/işletim sistemi TTS'i bu metni okur.
library;

const Map<String, String> letterSpeechMap = {
  'elif': 'أَلِف',
  'be': 'بَاء',
  'te': 'تَاء',
  'se': 'ثَاء',
  'cim': 'جِيم',
  'ha': 'حَاء',
  'hi': 'خَاء',
  'dal': 'دَال',
  'zel': 'ذَال',
  'ra': 'رَاء',
  'ra_ince': 'رِ',
  'ra_kalin': 'رَ',
  'ze': 'زَاي',
  'sin': 'سِين',
  'shin': 'شِين',
  'sad': 'صَاد',
  'dad': 'ضَاد',
  'ti': 'طَاء',
  'zi': 'ظَاء',
  'ayn': 'عَيْن',
  'gayn': 'غَيْن',
  'fe': 'فَاء',
  'kaf': 'قَاف',
  'kef': 'كَاف',
  'lam': 'لَام',
  'mim': 'مِيم',
  'nun': 'نُون',
  'he': 'هَاء',
  'vav': 'وَاو',
  'ye': 'يَاء',
};

/// `audio/letters/be.mp3` → `be` gibi dosya yolundan harf kimliği çıkarır.
String? speechTextForAudioPath(String path) {
  final file = path.split('/').last;
  final id = file.replaceAll(RegExp(r'\.(mp3|wav|ogg)$'), '');
  return letterSpeechMap[id];
}
