import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/app_theme_service.dart';

class _C {
  static Color get nuit => AppThemeService.instance.nuit;
  static Color get nuit2 => AppThemeService.instance.nuit2;
  static Color get nuit3 => AppThemeService.instance.nuit3;
  static Color get or => AppThemeService.instance.or;
  static Color get orClair => AppThemeService.instance.orClair;
  static Color get vert => AppThemeService.instance.vert;
  static Color get rouge => AppThemeService.instance.rouge;
  static Color get ivoire => AppThemeService.instance.ivoire;
  static Color get texte => AppThemeService.instance.texte;
}

TextStyle _serif(double size,
    {Color? color, FontWeight weight = FontWeight.w700}) {
  return TextStyle(
    fontFamily: 'Georgia',
    fontFamilyFallback: const ['Times New Roman', 'serif'],
    fontSize: size,
    color: color ?? _C.ivoire,
    fontWeight: weight,
  );
}

class AdminThemeTab extends StatefulWidget {
  const AdminThemeTab({super.key});
  @override
  State<AdminThemeTab> createState() => _AdminThemeTabState();
}

class _AdminThemeTabState extends State<AdminThemeTab> {
  bool _loading = true;
  List<Map<String, dynamic>> _themes = [];
  SupabaseClient get _db => Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await _db.from('app_theme').select().order('categorie').order('nom');
      setState(() {
        _themes = List<Map<String, dynamic>>.from(res);
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
      _toast('Erreur : $e', rouge: true);
    }
  }

  Future<void> _updateColor(String nom, String nouvelleValeur) async {
    try {
      await _db.from('app_theme').update({
        'valeur': nouvelleValeur,
        'modifie_le': DateTime.now().toIso8601String(),
      }).eq('nom', nom);

      final c = _hexToColor(nouvelleValeur);
      if (c != null) {
        AppThemeService.instance.setLocal(nom, c);
      }
      _toast('Couleur "$nom" mise à jour → $nouvelleValeur');
      await AppThemeService.instance.reload();
      await _load();
    } catch (e) {
      _toast('Erreur : $e', rouge: true);
    }
  }

  Future<void> _appliquerPreset(Map<String, String> preset, String nom) async {
    try {
      for (final e in preset.entries) {
        await _db.from('app_theme').update({
          'valeur': e.value,
          'modifie_le': DateTime.now().toIso8601String(),
        }).eq('nom', e.key);
        final c = _hexToColor(e.value);
        if (c != null) AppThemeService.instance.setLocal(e.key, c);
      }
      await AppThemeService.instance.reload();
      await _load();
      _toast('$nom appliquée ✅ Rechargez la page pour voir tout le site');
    } catch (e) {
      _toast('Erreur : $e', rouge: true);
    }
  }

  static const _presetClair = {
    'nuit': '#FBF7EE', 'nuit2': '#FFFFFF', 'nuit3': '#EFE7D6',
    'ivoire': '#14201C', 'encre': '#06332E', 'texte': '#3E4A45',
    'or': '#A87B1F', 'orClair': '#8A6417', 'vert': '#0A5C4B',
    'teal': '#0F766E', 'violet': '#7A4E8C', 'rouge': '#B4473A', 'bleu': '#0B1B3D', 'carte': '#14201C',
  };

  static const _presetSombre = {
    'nuit': '#0B2B2F', 'nuit2': '#0E3A3D', 'nuit3': '#071D20',
    'ivoire': '#F2F6F4', 'encre': '#10201F', 'texte': '#4A5A57',
    'or': '#E0A82E', 'orClair': '#F0BD4A', 'vert': '#1D7A52',
    'teal': '#2F7D6D', 'violet': '#7A4E8C', 'rouge': '#B4473A', 'bleu': '#0B1B3D', 'carte': '#14201C',
  };

  Color? _hexToColor(String hex) {
    var h = hex.trim();
    if (h.startsWith('#')) h = h.substring(1);
    if (h.length == 6) h = 'FF$h';
    if (h.length != 8) return null;
    final v = int.tryParse(h, radix: 16);
    if (v == null) return null;
    return Color(v);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return Center(child: CircularProgressIndicator(color: _C.or));

    final byCategorie = <String, List<Map<String, dynamic>>>{};
    for (final t in _themes) {
      final cat = (t['categorie'] as String?) ?? 'autre';
      byCategorie.putIfAbsent(cat, () => []).add(t);
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [_C.or, _C.orClair],
              begin: Alignment.topLeft, end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              const Icon(Icons.palette, color: Colors.black54, size: 36),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Apparence de l\'application', style: _serif(20, color: Colors.black)),
                    const SizedBox(height: 4),
                    const Text('Modifie les couleurs de la Ligue en direct', style: TextStyle(color: Colors.black87, fontSize: 12)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(child: ElevatedButton.icon(
            icon: const Icon(Icons.light_mode, size: 18),
            label: const Text('Charte claire IANEL'),
            style: ElevatedButton.styleFrom(
                backgroundColor: _C.vert, foregroundColor: _C.ivoire,
                padding: const EdgeInsets.symmetric(vertical: 14)),
            onPressed: () => _appliquerPreset(_presetClair, 'Charte claire IANEL'),
          )),
          const SizedBox(width: 10),
          Expanded(child: OutlinedButton.icon(
            icon: const Icon(Icons.dark_mode, size: 18),
            label: const Text('Retour sombre'),
            style: OutlinedButton.styleFrom(
                foregroundColor: _C.ivoire,
                padding: const EdgeInsets.symmetric(vertical: 14)),
            onPressed: () => _appliquerPreset(_presetSombre, 'Charte sombre'),
          )),
        ]),
        const SizedBox(height: 20),
        _section('Fond (nuit)', byCategorie['fond'] ?? [], 'Couleurs de fond : pages sombres, cartes, footer'),
        _section('Accent', byCategorie['accent'] ?? [], 'Couleurs d\'accent : or, vert, teal, violet, rouge'),
        _section('Texte', byCategorie['texte'] ?? [], 'Couleurs de texte sur fond clair'),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _C.nuit3,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: _C.or),
          ),
          child: Row(
            children: [
              Icon(Icons.info_outline, color: _C.or, size: 20),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Les changements sont appliqués à tous les utilisateurs au prochain chargement de l\'app. Aucun redéploiement nécessaire.',
                  style: TextStyle(color: _C.ivoire, fontSize: 11, height: 1.5),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _section(String titre, List<Map<String, dynamic>> items, String desc) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 16, bottom: 4),
          child: Text(titre, style: _serif(16, color: _C.orClair)),
        ),
        Text(desc, style: TextStyle(color: _C.texte, fontSize: 11)),
        const SizedBox(height: 10),
        ...items.map((t) => _ColorTile(t: t, hexToColor: _hexToColor, onApply: _updateColor)),
        const SizedBox(height: 8),
      ],
    );
  }

  void _toast(String msg, {bool rouge = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      backgroundColor: rouge ? _C.rouge : _C.vert,
      content: Text(msg, style: TextStyle(color: _C.ivoire)),
      duration: const Duration(seconds: 2),
    ));
  }
}


class _ColorTile extends StatefulWidget {
  final Map<String, dynamic> t;
  final Color? Function(String) hexToColor;
  final Future<void> Function(String, String) onApply;
  const _ColorTile({required this.t, required this.hexToColor, required this.onApply});
  @override
  State<_ColorTile> createState() => _ColorTileState();
}

class _ColorTileState extends State<_ColorTile> {
  late final TextEditingController _ctrl =
      TextEditingController(text: '${widget.t['valeur']}');

  @override
  Widget build(BuildContext context) {
    final nom = '${widget.t['nom']}';
    final c = widget.hexToColor(_ctrl.text) ?? Colors.grey;
    final modifie = _ctrl.text.trim().toLowerCase() !=
        '${widget.t['valeur']}'.toLowerCase();
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _C.nuit2,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: modifie ? _C.or : _C.ivoire.withOpacity(0.12)),
      ),
      child: Row(
        children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(
              color: c,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: _C.ivoire.withOpacity(0.24), width: 2),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(nom, style: _serif(14, color: _C.orClair)),
                if (widget.t['description'] != null)
                  Text('${widget.t['description']}',
                      style: TextStyle(color: _C.texte, fontSize: 10)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 110,
            child: TextField(
              controller: _ctrl,
              onChanged: (_) => setState(() {}),
              style: TextStyle(color: _C.ivoire, fontSize: 12, fontFamily: 'monospace'),
              decoration: InputDecoration(
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                filled: true,
                fillColor: _C.nuit3,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(6),
                  borderSide: BorderSide(color: _C.ivoire.withOpacity(0.12)),
                ),
              ),
              onSubmitted: (v) {
                if (v.length >= 6) widget.onApply(nom, v);
              },
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: modifie && _ctrl.text.length >= 6
                ? () => widget.onApply(nom, _ctrl.text.trim())
                : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: _C.vert,
              foregroundColor: _C.ivoire,
              disabledBackgroundColor: _C.ivoire.withOpacity(0.12),
              disabledForegroundColor: _C.ivoire.withOpacity(0.38),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Appliquer',
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12)),
          ),
        ],
      ),
    );
  }
}
