import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../controllers/parent_settings_controller.dart';
import 'parent_settings_screen.dart';

/// 4 haneli PIN kapısı — ebeveyn ayarlarına giriş.
class ParentGateScreen extends ConsumerStatefulWidget {
  const ParentGateScreen({super.key});

  @override
  ConsumerState<ParentGateScreen> createState() => _ParentGateScreenState();
}

class _ParentGateScreenState extends ConsumerState<ParentGateScreen> {
  final _controllers = List.generate(4, (_) => TextEditingController());
  final _focus = List.generate(4, (_) => FocusNode());
  String? _error;

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focus) {
      f.dispose();
    }
    super.dispose();
  }

  String get _pin => _controllers.map((c) => c.text).join();

  void _onDigit(int index, String value) {
    setState(() => _error = null);
    if (value.length == 1 && index < 3) {
      _focus[index + 1].requestFocus();
    }
    if (_pin.length == 4) {
      _submit();
    }
  }

  void _submit() {
    if (ref.read(parentSettingsProvider.notifier).verifyPin(_pin)) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const ParentSettingsScreen()),
      );
      return;
    }
    setState(() {
      _error = 'PIN yanlış';
      for (final c in _controllers) {
        c.clear();
      }
    });
    _focus[0].requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(parentSettingsProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.black87,
        title: const Text(
          'Ebeveyn',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'PIN girin',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 22,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              settings.pinIsDefault
                  ? 'Varsayılan PIN: 1234 — ayarlardan değiştirin'
                  : 'Ebeveyn ayarlarına erişmek için 4 haneli PIN',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: settings.pinIsDefault
                    ? const Color(0xFFE67E22)
                    : Colors.black54,
              ),
            ),
            const SizedBox(height: 28),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(4, (i) {
                return Container(
                  width: 56,
                  height: 64,
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  child: TextField(
                    controller: _controllers[i],
                    focusNode: _focus[i],
                    autofocus: i == 0,
                    textAlign: TextAlign.center,
                    keyboardType: TextInputType.number,
                    obscureText: true,
                    maxLength: 1,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    decoration: InputDecoration(
                      counterText: '',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onChanged: (v) => _onDigit(i, v),
                    onTap: () => _controllers[i].selection =
                        TextSelection(baseOffset: 0, extentOffset: 1),
                  ),
                );
              }),
            ),
            if (_error != null) ...[
              const SizedBox(height: 16),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFFE74C3C),
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
            const Spacer(),
            Text(
              'Bu alan çocuklar için değil — ayarlar ebeveyn içindir.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: Colors.black.withOpacity(0.4),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
