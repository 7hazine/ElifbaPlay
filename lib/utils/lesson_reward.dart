import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../controllers/energy_controller.dart';

/// Can/süre ödülü: yalnızca 3 yıldız VEYA önceki yıldız rekoru kırılınca.
/// Aksi halde sadece XP (çağıran taraf XP'yi ayrıca verir).
bool shouldGrantLessonEnergyReward({
  required int starsEarned,
  required int previousBestStars,
}) {
  return starsEarned >= 3 || starsEarned > previousBestStars;
}

void maybeGrantLessonEnergyReward(
  WidgetRef ref, {
  required int starsEarned,
  required int previousBestStars,
}) {
  if (shouldGrantLessonEnergyReward(
    starsEarned: starsEarned,
    previousBestStars: previousBestStars,
  )) {
    ref.read(energyProvider.notifier).addLessonReward();
  }
}
