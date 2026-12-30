import 'dart:math';
import '../../core/app_theme_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

class _C {
  static Color get ivoire => AppThemeService.instance.ivoire;
  static Color get nuit2 => AppThemeService.instance.nuit2;
  static Color get nuit3 => AppThemeService.instance.nuit3;
  static Color get or => AppThemeService.instance.or;
  static Color get orClair => AppThemeService.instance.orClair;
  static Color get vert => AppThemeService.instance.vert;
  static Color get rouge => AppThemeService.instance.rouge;
  static Color get teal => AppThemeService.instance.teal;
}

const _base = 'https://neurocitoyenapp.africa-neuro-educ.org';

String lienParticipant(String room, String titre) =>
    '$_base/salle?salle=${Uri.encodeComponent(room)}&titre=${Uri.encodeComponent(titre)}';

class AdminSalleTab extends StatefulWidget {
  const AdminSalleTab({super.key});
  @override
  State<AdminSalleTab> createState() => _AdminSalleTabState();
}

class _AdminSalleTabState extends State<AdminSalleTab> {
  bool _loading = true;
  List<Map<String, dynamic>> _salles = [];
  final _titreCtrl = TextEditingController();
  final _dateCtrl = TextEditingController();
  SupabaseClient get _db => Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await _db
          .from('salles_ianel')
          .select()
          .order('created_at', ascending: false);
      setState(() {
        _salles = List<Map<String, dynamic>>.from(res);
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
      _toast('Erreur : $e', rouge: true);
    }
  }

  String _slug(String s) {
    const accents = {
      'à': 'a', 'á': 'a', 'â': 'a', 'ä': 'a', 'è': 'e', 'é': 'e',
      'ê': 'e', 'ë': 'e', 'ì': 'i', 'í': 'i', 'î': 'i', 'ï': 'i',
      'ò': 'o', 'ó': 'o', 'ô': 'o', 'ö': 'o', 'ù': 'u', 'ú': 'u',
      'û': 'u', 'ü': 'u', 'ç': 'c', 'ñ': 'n',
    };
    var out = s.toLowerCase();
    accents.forEach((k, v) => out = out.replaceAll(k, v));
    out = out.replaceAll(RegExp(r'[^a-z0-9]+'), '-');
    out = out.replaceAll(RegExp(r'^-+|-+$'), '');
    if (out.length > 40) out = out.substring(0, 40);
    return out.isEmpty ? 'session' : out;
  }

  String _code() {
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    final r = Random.secure();
    return List.generate(6, (_) => chars[r.nextInt(chars.length)]).join();
  }

  Future<void> _creer() async {
    var titre = _titreCtrl.text.trim();
    final date = _dateCtrl.text.trim();
    if (titre.isEmpty) titre = 'Session IANEL';
    final room = 'IANEL-${_slug(titre)}-${_code()}';
    try {
      await _db.from('salles_ianel').insert({
        'titre': titre,
        'date_prevue': date.isEmpty ? null : date,
        'room': room,
      });
      _titreCtrl.clear();
      _dateCtrl.clear();
      _toast('Lien créé, copiez-le pour vos participants');
      await _load();
    } catch (e) {
      _toast('Erreur : $e', rouge: true);
    }
  }

  Future<void> _supprimer(Map<String, dynamic> s) async {
    try {
      await _db.from('salles_ianel').delete().eq('id', s['id']);
      _toast('Salle supprimée de la liste');
      await _load();
    } catch (e) {
      _toast('Erreur : $e', rouge: true);
    }
  }

  void _toast(String msg, {bool rouge = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      backgroundColor: rouge ? _C.rouge : _C.vert,
      content: Text(msg, style: TextStyle(color: _C.ivoire)),
      duration: const Duration(seconds: 3),
    ));
  }

  Widget _champ(String label, TextEditingController ctrl, String hint) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: _C.ivoire.withOpacity(0.54), fontSize: 11)),
        const SizedBox(height: 6),
        TextField(
          controller: ctrl,
          style: TextStyle(color: _C.ivoire, fontSize: 13),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: _C.ivoire.withOpacity(0.30), fontSize: 12),
            filled: true,
            fillColor: _C.nuit3,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide.none,
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Center(child: CircularProgressIndicator(color: _C.or));
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Salle virtuelle IANEL',
            style: TextStyle(
                color: _C.orClair, fontSize: 20, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Text(
            'Un lien peut être créé et envoyé bien avant la date. Rien à activer le jour J. Le code aléatoire rend la salle impossible à deviner.',
            style: TextStyle(color: _C.ivoire.withOpacity(0.54), fontSize: 12, height: 1.5)),
        const SizedBox(height: 16),
        _champ('Titre de la session', _titreCtrl,
            'Ex : Atelier Ludopédagogie — 15 mars 2027'),
        const SizedBox(height: 12),
        _champ('Date prévue, repère (AAAA-MM-JJ)', _dateCtrl, '2027-03-15'),
        const SizedBox(height: 14),
        ElevatedButton.icon(
          onPressed: _creer,
          icon: const Icon(Icons.add_link, size: 18),
          label: const Text('Générer le lien',
              style: TextStyle(fontWeight: FontWeight.w900)),
          style: ElevatedButton.styleFrom(
            backgroundColor: _C.teal,
            foregroundColor: _C.ivoire,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
        const SizedBox(height: 20),
        if (_salles.isEmpty)
          Text('Aucun lien créé pour l\'instant.',
              style: TextStyle(color: _C.ivoire.withOpacity(0.54), fontSize: 13)),
        ..._salles.map((s) {
          final lien = lienParticipant('${s['room']}', '${s['titre']}');
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _C.nuit2,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _C.ivoire.withOpacity(0.12)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                    '${s['titre']}${s['date_prevue'] != null ? ' — ${s['date_prevue']}' : ''}',
                    style: TextStyle(
                        color: _C.ivoire,
                        fontSize: 14,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                SelectableText(lien,
                    style: TextStyle(
                        color: _C.ivoire.withOpacity(0.54), fontSize: 11)),
                const SizedBox(height: 10),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  ElevatedButton.icon(
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: lien));
                      _toast('Lien participant copié');
                    },
                    icon: const Icon(Icons.copy, size: 15),
                    label: const Text('Copier lien participant',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                    style: ElevatedButton.styleFrom(
                        backgroundColor: _C.teal, foregroundColor: _C.ivoire),
                  ),
                  ElevatedButton.icon(
                    onPressed: () async {
                      final uri = Uri.parse(
                          'https://framatalk.org/${s['room']}#userInfo.displayName=%22IANEL%22');
                      await launchUrl(uri,
                          mode: LaunchMode.externalApplication);
                    },
                    icon: const Icon(Icons.video_call, size: 15),
                    label: const Text('Rejoindre comme modérateur',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                    style: ElevatedButton.styleFrom(
                        backgroundColor: _C.or, foregroundColor: Colors.black),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _supprimer(s),
                    icon: const Icon(Icons.delete, size: 15),
                    label: const Text('Supprimer',
                        style: TextStyle(fontSize: 12)),
                    style: OutlinedButton.styleFrom(
                        foregroundColor: _C.rouge,
                        side: BorderSide(color: _C.rouge)),
                  ),
                ]),
              ],
            ),
          );
        }),
      ],
    );
  }
}
