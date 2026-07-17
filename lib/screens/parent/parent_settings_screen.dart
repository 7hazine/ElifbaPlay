import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../controllers/energy_controller.dart';
import '../../controllers/hadith_controller.dart';
import '../../controllers/learn_controller.dart';
import '../../controllers/parent_settings_controller.dart';
import '../../controllers/score_controller.dart';
import '../../controllers/streak_controller.dart';
import '../../controllers/surah_controller.dart';
import '../../services/audio_service.dart';

/// Ebeveyn ayarları: süre tavanı, ses, PIN, çocuk özeti.
class ParentSettingsScreen extends ConsumerStatefulWidget {
  const ParentSettingsScreen({super.key});

  @override
  ConsumerState<ParentSettingsScreen> createState() =>
      _ParentSettingsScreenState();
}

class _ParentSettingsScreenState extends ConsumerState<ParentSettingsScreen> {
  final _newPin = TextEditingController();
  final _confirmPin = TextEditingController();
  String? _pinMsg;

  @override
  void dispose() {
    _newPin.dispose();
    _confirmPin.dispose();
    super.dispose();
  }

  Future<void> _changePin() async {
    final a = _newPin.text.trim();
    final b = _confirmPin.text.trim();
    if (a.length != 4 || int.tryParse(a) == null) {
      setState(() => _pinMsg = 'PIN 4 rakam olmalı');
      return;
    }
    if (a != b) {
      setState(() => _pinMsg = 'PIN\'ler eşleşmiyor');
      return;
    }
    await ref.read(parentSettingsProvider.notifier).setPin(a);
    _newPin.clear();
    _confirmPin.clear();
    setState(() => _pinMsg = 'PIN güncellendi');
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(parentSettingsProvider);
    final score = ref.watch(scoreProvider);
    final streak = ref.watch(streakProvider);
    final surah = ref.watch(surahProvider);
    final hadith = ref.watch(hadithProvider);
    final learn = ref.watch(learnProvider);
    final energy = ref.watch(energyProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.black87,
        title: const Text(
          'Ebeveyn ayarları',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          if (settings.pinIsDefault)
            Container(
              padding: const EdgeInsets.all(14),
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF3E0),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFFFB74D)),
              ),
              child: const Text(
                'Varsayılan PIN (1234) hâlâ aktif. Güvenlik için değiştirin.',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: Color(0xFFE65100),
                ),
              ),
            ),
          _SectionTitle('Çocuk özeti'),
          _SummaryCard(
            rows: [
              ('Seviye', '${score.level}'),
              ('XP', '${score.totalScore}'),
              ('Yıldız', '${score.stars}'),
              ('Seri', '${streak.currentStreak} gün'),
              ('Sure', '${surah.completedCount}'),
              ('Hadis', '${hadith.completedCount}'),
              ('Elifba ders', '${learn.completedCount}'),
              ('Kalan süre', '${energy.remainingMinutes} dk'),
              ('Can', '${energy.hearts}/${EnergyState.maxHearts}'),
            ],
          ),
          const SizedBox(height: 18),
          _SectionTitle('Günlük oyun süresi'),
          Text(
            'Tavan: ${settings.dailyMinutesCap} dakika',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          Slider(
            value: settings.dailyMinutesCap.toDouble(),
            min: ParentSettingsState.minDailyMinutes.toDouble(),
            max: ParentSettingsState.maxDailyMinutes.toDouble(),
            divisions: ((ParentSettingsState.maxDailyMinutes -
                        ParentSettingsState.minDailyMinutes) ~/
                    5),
            label: '${settings.dailyMinutesCap} dk',
            onChanged: (v) {
              final minutes = (v / 5).round() * 5;
              ref
                  .read(parentSettingsProvider.notifier)
                  .setDailyMinutesCap(minutes);
              ref
                  .read(energyProvider.notifier)
                  .applyParentDailyMinutes(minutes);
            },
          ),
          const SizedBox(height: 8),
          _SectionTitle('Ses'),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text(
              'Ses açık',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            subtitle: const Text('Fon müziği, harf sesleri ve efektler'),
            value: settings.soundEnabled,
            onChanged: (v) async {
              await ref
                  .read(parentSettingsProvider.notifier)
                  .setSoundEnabled(v);
              ref.read(audioServiceProvider).soundEnabled = v;
            },
          ),
          const SizedBox(height: 8),
          _SectionTitle('PIN değiştir'),
          TextField(
            controller: _newPin,
            keyboardType: TextInputType.number,
            obscureText: true,
            maxLength: 4,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
              labelText: 'Yeni PIN',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _confirmPin,
            keyboardType: TextInputType.number,
            obscureText: true,
            maxLength: 4,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
              labelText: 'Tekrar',
              border: OutlineInputBorder(),
            ),
          ),
          if (_pinMsg != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                _pinMsg!,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: _pinMsg!.contains('güncellendi')
                      ? const Color(0xFF2E7D32)
                      : const Color(0xFFC62828),
                ),
              ),
            ),
          FilledButton(
            onPressed: _changePin,
            child: const Text('PIN kaydet'),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 4),
      child: Text(
        text,
        style: const TextStyle(
          fontWeight: FontWeight.w900,
          fontSize: 16,
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.rows});
  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black12),
      ),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const Divider(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text(
                    rows[i].$1,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: Colors.black.withOpacity(0.55),
                    ),
                  ),
                ),
                Text(
                  rows[i].$2,
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
