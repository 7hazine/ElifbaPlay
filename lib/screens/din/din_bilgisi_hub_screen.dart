import 'package:flutter/material.dart';

import '../hadith/hadith_path_screen.dart';
import '../surah/surah_memorize_screen.dart';
import '../surah/surah_path_screen.dart';
import 'dinimi_screen.dart';
import 'namaz_hub_screen.dart';

/// Din Bilgisi merkezi: Hadis · Namaz · Dinimi Öğreniyorum.
class DinBilgisiHubScreen extends StatelessWidget {
  const DinBilgisiHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFE8F5E9), Color(0xFFFFF8E1)],
        ),
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: SizedBox(
              height: 150,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    'assets/images/din_bilgisi_banner.png',
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: const Color(0xFF16A085),
                    ),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [
                          Colors.black.withOpacity(0.55),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          'Din Bilgisi',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 28,
                          ),
                        ),
                        Text(
                          'Hadis · Namaz · Temel bilgiler',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          _HubCard(
            title: 'Hadis Bahçesi',
            subtitle: 'Bitimsiz yol · ezber · tekrar',
            image: 'assets/images/hadith_banner.png',
            gradient: const [Color(0xFF16A085), Color(0xFF1ABC9C)],
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const HadithPathScreen()),
            ),
          ),
          const SizedBox(height: 12),
          _HubCard(
            title: 'Namaz Öğreniyorum',
            subtitle: 'Dualar · nasıl kılınır · sıralama',
            image: 'assets/images/namaz_card.png',
            gradient: const [Color(0xFF5B8CFF), Color(0xFF7E57C2)],
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const NamazHubScreen()),
            ),
          ),
          const SizedBox(height: 12),
          _HubCard(
            title: 'Dinimi Öğreniyorum',
            subtitle: '5 şart · 6 iman · temel adap',
            image: 'assets/images/dinimi_card.png',
            gradient: const [Color(0xFFFF9F43), Color(0xFFFF6B9D)],
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const DinimiScreen()),
            ),
          ),
          const SizedBox(height: 12),
          _HubCard(
            title: 'Sure Yolculuğu',
            subtitle: 'Fatiha ve kısa sureleri öğren',
            image: 'assets/images/din_bilgisi_banner.png',
            gradient: const [Color(0xFF00BFB3), Color(0xFF00A8A8)],
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SurahPathScreen()),
            ),
          ),
          const SizedBox(height: 12),
          _HubCard(
            title: 'Sure Ezber',
            subtitle: 'Parçala · ezberle · birleştir quiz',
            image: 'assets/images/din_bilgisi_banner.png',
            gradient: const [Color(0xFF8E7CC3), Color(0xFF5B8CFF)],
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const SurahMemorizePickerScreen(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HubCard extends StatelessWidget {
  const _HubCard({
    required this.title,
    required this.subtitle,
    required this.image,
    required this.gradient,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final String image;
  final List<Color> gradient;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: SizedBox(
            height: 120,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  image,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: gradient),
                    ),
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.black.withOpacity(0.55),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              title,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 20,
                              ),
                            ),
                            Text(
                              subtitle,
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.9),
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.arrow_forward_rounded,
                          color: Colors.white),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
