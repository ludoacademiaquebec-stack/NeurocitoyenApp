import 'package:flutter/material.dart';
import '../../core/app_theme_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../widgets/app_scaffold.dart';

class _C {
  static Color get ivoire => AppThemeService.instance.ivoire;
  static Color get nuit => AppThemeService.instance.nuit;
  static Color get nuit2 => AppThemeService.instance.nuit2;
  static Color get nuit3 => AppThemeService.instance.nuit3;
  static Color get or => AppThemeService.instance.or;
  static Color get orClair => AppThemeService.instance.orClair;
}

TextStyle _serif(double size, {Color? color, FontWeight weight = FontWeight.w700}) {
  return TextStyle(
    fontFamily: 'Georgia',
    fontFamilyFallback: const ['Times New Roman', 'serif'],
    fontSize: size,
    color: color ?? _C.ivoire,
    fontWeight: weight,
  );
}

class AgoraScreen extends StatefulWidget {
  const AgoraScreen({super.key});
  @override
  State<AgoraScreen> createState() => _AgoraScreenState();
}

class _AgoraScreenState extends State<AgoraScreen> {
  String _paysId = 'BJ';
  String _paysNom = 'Bénin';
  bool _loading = true;
  List<Map<String, dynamic>> _posts = [];

  static const _agoraExterneUrl = 'https://2asinternational.org/agora/';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _paysId = prefs.getString('pays_id') ?? 'BJ';
      _paysNom = _paysId;
    });

    try {
      final country = await Supabase.instance.client
          .from('countries')
          .select('nom')
          .eq('id', _paysId)
          .maybeSingle();
      if (country != null) {
        setState(() => _paysNom = country['nom'] as String? ?? _paysId);
      }

      try {
        final res = await Supabase.instance.client
            .from('agora_posts')
            .select()
            .eq('pays_id', _paysId)
            .order('created_at', ascending: false)
            .limit(30);
        _posts = List<Map<String, dynamic>>.from(res);
      } catch (_) {}
    } catch (_) {}

    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Mon Agora',
      child: _loading
          ? Center(child: CircularProgressIndicator(color: _C.or))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _header(),
                const SizedBox(height: 16),
                if (_paysId == 'BJ') _agoraExterneCard(),
                if (_paysId != 'BJ') _agoraACreerCard(),
                const SizedBox(height: 20),
                _postsTitle(),
                const SizedBox(height: 10),
                if (_posts.isEmpty)
                  _emptyPosts()
                else
                  ..._posts.map(_postTile),
              ],
            ),
    );
  }

  Widget _header() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [_C.or, Color(0xFF8B6914)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'AGORA',
            style: TextStyle(
              color: Colors.black54,
              fontSize: 11,
              letterSpacing: 3,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text('Agora de $_paysNom',
              style: _serif(24, color: Colors.black, weight: FontWeight.w900)),
          const SizedBox(height: 8),
          const Text(
            'L\'Agora est la place publique de ta Cité. Ici, tu échanges avec les autres Neurocitoyens de ton pays.',
            style: TextStyle(color: Colors.black87, fontSize: 13, height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _agoraExterneCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _C.nuit3,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _C.or.withOpacity(0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.open_in_new, color: _C.or, size: 20),
              const SizedBox(width: 8),
              Text('Agora Bénin (plateforme active)',
                  style: _serif(16)),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'La plateforme Agora du Bénin est déjà active sur 2asinternational.org. Ouvre-la pour rejoindre les échanges.',
            style: TextStyle(color: _C.ivoire.withOpacity(0.70), fontSize: 12, height: 1.5),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () async {
                final uri = Uri.parse(_agoraExterneUrl);
                try {
                  if (await canLaunchUrl(uri)) {
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                  } else {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          backgroundColor: _C.nuit2,
                          content: Text('Impossible d\'ouvrir le lien',
                              style: TextStyle(color: _C.or)),
                        ),
                      );
                    }
                  }
                } catch (_) {}
              },
              icon: const Icon(Icons.open_in_new, size: 16),
              label: const Text('OUVRIR L\'AGORA BÉNIN'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _C.or,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _agoraACreerCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _C.nuit3,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _C.ivoire.withOpacity(0.24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.construction, color: _C.or, size: 20),
              const SizedBox(width: 8),
              Text('Agora $_paysNom en préparation',
                  style: _serif(16)),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'L\'Agora de ton pays est en cours de création. Nous cherchons des ambassadeurs pour la lancer. '
            'Contacte-nous si tu veux être le premier Agoranome de ta Cité.',
            style: TextStyle(color: _C.ivoire.withOpacity(0.70), fontSize: 12, height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _postsTitle() {
    return Row(
      children: [
        Icon(Icons.forum, color: _C.or, size: 18),
        const SizedBox(width: 8),
        Text('Discussions locales', style: _serif(18)),
      ],
    );
  }

  Widget _emptyPosts() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _C.nuit3,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _C.ivoire.withOpacity(0.12)),
      ),
      child: Column(
        children: [
          Icon(Icons.chat_bubble_outline, color: _C.ivoire.withOpacity(0.38), size: 40),
          const SizedBox(height: 10),
          Text(
            'Aucune discussion dans l\'Agora de $_paysNom',
            style: TextStyle(color: _C.ivoire.withOpacity(0.54), fontSize: 13),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text('Sois le premier à publier !',
              style: TextStyle(color: _C.ivoire.withOpacity(0.38), fontSize: 11)),
        ],
      ),
    );
  }

  Widget _postTile(Map<String, dynamic> p) {
    final date = p['created_at']?.toString() ?? '';
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _C.nuit3,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _C.ivoire.withOpacity(0.10)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(p['titre'] ?? 'Sans titre',
              style: TextStyle(
                  color: _C.ivoire, fontWeight: FontWeight.bold, fontSize: 14)),
          const SizedBox(height: 4),
          Text(p['contenu'] ?? '',
              style: TextStyle(color: _C.ivoire.withOpacity(0.70), fontSize: 12, height: 1.5)),
          if (date.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              date.length >= 10 ? date.substring(0, 10) : date,
              style: TextStyle(color: _C.ivoire.withOpacity(0.38), fontSize: 10),
            ),
          ],
        ],
      ),
    );
  }
}
