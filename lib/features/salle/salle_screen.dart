import 'package:flutter/material.dart';
import '../../core/app_theme_service.dart';
import 'package:url_launcher/url_launcher.dart';

class SalleScreen extends StatelessWidget {
  final String room;
  final String titre;
  const SalleScreen({super.key, required this.room, required this.titre});

  @override
  Widget build(BuildContext context) {
    const teal = Color(0xFF1A4A5A);
    const gold = Color(0xFFC49B6C);
    const cream = Color(0xFFFDFCF9);
    return Scaffold(
      backgroundColor: cream,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Image.asset('assets/logo_ianel.png', height: 64),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Text(
                        'INSTITUT AFRICAIN DE NEURO-ÉDUCATION,\nLUDOPÉDAGOGIE & NEUROCITOYENNETÉ (IANEL)',
                        style: TextStyle(fontSize: 11, letterSpacing: 0.8, color: Color(0xFF6B7A8A), height: 1.4)),
                  ),
                  const SizedBox(width: 14),
                  Column(children: [
                    Image.asset('assets/logo_ligue.jpg', height: 64),
                    const SizedBox(height: 4),
                    const Text('LIGUE PANAFRICAINE\nDES NEUROCITOYENS',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 8, letterSpacing: 0.8, color: Color(0xFF6B7A8A), height: 1.3)),
                  ]),
                ]),
                const SizedBox(height: 28),
                Container(
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: AppThemeService.instance.ivoire,
                    border: Border.all(color: const Color(0xFFEFE8DF)),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                            color: teal, borderRadius: BorderRadius.circular(999)),
                        child: Text('● Session IANEL',
                            style: TextStyle(color: AppThemeService.instance.ivoire, fontSize: 11, fontWeight: FontWeight.w600)),
                      ),
                      const SizedBox(height: 14),
                      Text(titre.isEmpty ? 'Salle virtuelle IANEL' : titre,
                          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w600, color: teal, height: 1.15)),
                      const SizedBox(height: 10),
                      const Text(
                          'Cliquez sur « Rejoindre » : la salle s\'ouvre directement sur Jitsi Meet, gratuit, sans compte ni installation.',
                          style: TextStyle(fontSize: 15, color: Color(0xFF6B7A8A), height: 1.6)),
                      const SizedBox(height: 20),
                      ElevatedButton(
                        onPressed: () async {
                          final uri = Uri.parse('https://framatalk.org/$room');
                          await launchUrl(uri, mode: LaunchMode.externalApplication);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: teal, foregroundColor: AppThemeService.instance.ivoire,
                          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: const Text('Rejoindre la session →',
                            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                      ),
                      const SizedBox(height: 18),
                      const Divider(color: Color(0xFFEFE8DF)),
                      const SizedBox(height: 6),
                      const Text(
                          'Ponctualité · Écoute et bienveillance, micro coupé hors prise de parole · Confidentialité des échanges · Enregistrement seulement annoncé et validé par le modérateur.',
                          style: TextStyle(fontSize: 12, color: Color(0xFF6B7A8A), height: 1.6)),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Center(
                  child: Text('Session hébergée gratuitement via Framatalk (Jitsi) · Institut IANEL',
                      style: TextStyle(fontSize: 11, color: Color(0xFF9A8D80))),
                ),
                Container(height: 3, margin: const EdgeInsets.only(top: 14), color: gold),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
