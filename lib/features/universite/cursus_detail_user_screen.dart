import 'package:flutter/material.dart';
import '../../core/app_theme_service.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../widgets/app_scaffold.dart';
import 'module_detail_user_screen.dart';

class _C {
  static Color get ivoire => AppThemeService.instance.ivoire;
  static Color get nuit => AppThemeService.instance.nuit;
  static Color get nuit2 => AppThemeService.instance.nuit2;
  static Color get nuit3 => AppThemeService.instance.nuit3;
  static Color get or => AppThemeService.instance.or;
  static Color get orClair => AppThemeService.instance.orClair;
  static Color get vert => AppThemeService.instance.vert;
  static Color get rouge => AppThemeService.instance.rouge;
  static Color get violet => AppThemeService.instance.violet;
  static Color get teal => AppThemeService.instance.teal;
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

class CursusDetailUserScreen extends StatefulWidget {
  final Map<String, dynamic> cursus;
  const CursusDetailUserScreen({super.key, required this.cursus});

  @override
  State<CursusDetailUserScreen> createState() =>
      _CursusDetailUserScreenState();
}

class _CursusDetailUserScreenState extends State<CursusDetailUserScreen> {
  bool _loading = true;
  late Map<String, dynamic> _cursus;
  List<Map<String, dynamic>> _modules = [];
  Map<String, Map<String, dynamic>> _progress = {}; // moduleId -> progress
  String? _userId;
  List<Map<String, dynamic>> _sessions = [];
  List<Map<String, dynamic>> _seances = [];
  Set<String> _mesInscriptions = {};

  SupabaseClient get _db => Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    _cursus = Map<String, dynamic>.from(widget.cursus);
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      _userId = Supabase.instance.client.auth.currentUser?.id ?? prefs.getString('user_id');
      if (_userId == null) { await Future.delayed(const Duration(milliseconds: 2500)); _userId = Supabase.instance.client.auth.currentUser?.id ?? prefs.getString('user_id'); }

      final modules = await _db
          .from('cursus_modules')
          .select()
          .eq('cursus_id', _cursus['id'])
          .eq('actif', true)
          .order('ordre', ascending: true);

      // Charger la progression utilisateur
      Map<String, Map<String, dynamic>> progress = {};
      if (_userId != null) {
        try {
          final prog = await _db
              .from('user_cursus_progress')
              .select()
              .eq('user_id', _userId!)
              .eq('cursus_id', _cursus['id']);
          for (final p in prog) {
            final moduleId = p['module_id']?.toString();
            if (moduleId != null) {
              progress[moduleId] = Map<String, dynamic>.from(p);
            }
          }
        } catch (_) {}
      }

      // Cohortes de formation en groupe et leurs seances
      List<Map<String, dynamic>> sessions = [];
      List<Map<String, dynamic>> seances = [];
      Set<String> mesInscriptions = {};
      try {
        final sess = await _db
            .from('cursus_sessions')
            .select()
            .eq('cursus_id', _cursus['id'])
            .eq('actif', true)
            .order('date_debut');
        sessions = List<Map<String, dynamic>>.from(sess)
            .where((x) => x['statut'] == 'ouvert' || x['statut'] == 'en_cours')
            .toList();
        if (sessions.isNotEmpty) {
          final ids = sessions.map((x) => x['id']).toList();
          final sea = await _db
              .from('cursus_session_seances')
              .select()
              .inFilter('session_id', ids)
              .order('numero');
          seances = List<Map<String, dynamic>>.from(sea);
          // Ne montrer que les cohortes dont les seances sont planifiees
          final avecSeances = seances.map((x) => '${x['session_id']}').toSet();
          sessions =
              sessions.where((x) => avecSeances.contains('${x['id']}')).toList();
          if (_userId != null) {
            final ins = await _db
                .from('cursus_session_inscriptions')
                .select()
                .eq('user_id', _userId!)
                .inFilter('session_id', ids);
            mesInscriptions =
                ins.map((x) => '${x['session_id']}').toSet();
          }
        }
      } catch (_) {}

      setState(() {
        _sessions = sessions;
        _seances = seances;
        _mesInscriptions = mesInscriptions;
        final sorted = List<Map<String, dynamic>>.from(modules);
        sorted.sort((a, b) {
          final ao = (a['ordre'] as num?)?.toInt() ?? (a['numero'] as num?)?.toInt() ?? 0;
          final bo = (b['ordre'] as num?)?.toInt() ?? (b['numero'] as num?)?.toInt() ?? 0;
          return ao.compareTo(bo);
        });
        _modules = sorted;
        _progress = progress;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  /// Retourne le statut d'un module :
  /// -1 = verrouillé, 0 = à commencer, 1 = en cours, 2 = validé
  int _statutModule(int index) {
    if (index == 0) return _statutDepuisProgress(index);
    // Vérifier que le précédent est validé
    final prevId = _modules[index - 1]['id']?.toString();
    if (prevId == null) return 0;
    final prevProgress = _progress[prevId];
    if (prevProgress == null) return -1;
    if (prevProgress['statut'] != 'termine' &&
        prevProgress['statut'] != 'certifie') {
      return -1;
    }
    return _statutDepuisProgress(index);
  }

  int _statutDepuisProgress(int index) {
    final moduleId = _modules[index]['id']?.toString();
    if (moduleId == null) return 0;
    final p = _progress[moduleId];
    if (p == null) return 0;
    switch (p['statut']) {
      case 'termine':
      case 'certifie':
        return 2;
      case 'en_cours':
        return 1;
      default:
        return 0;
    }
  }

  int get _modulesValides => _modules
      .where((m) {
        final p = _progress[m['id']?.toString()];
        return p != null &&
            (p['statut'] == 'termine' || p['statut'] == 'certifie');
      })
      .length;

  double get _progressionCursus =>
      _modules.isEmpty ? 0 : _modulesValides / _modules.length;

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: '${_cursus['nom'] ?? 'Cursus'}',
      child: _loading
          ? Center(child: CircularProgressIndicator(color: _C.or))
          : RefreshIndicator(
              onRefresh: _load,
              color: _C.or,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _header(),
                  const SizedBox(height: 20),
                  _progressionCard(),
                  if (_sessions.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    _sectionTitle('🎥 FORMATION EN GROUPE'),
                    const SizedBox(height: 10),
                    ..._sessions.map(_sessionCard),
                  ],
                  const SizedBox(height: 20),
                  _sectionTitle('📚 MODULES DU CURSUS'),
                  const SizedBox(height: 10),
                  ..._modules.asMap().entries.map((entry) {
                    final index = entry.key;
                    final module = entry.value;
                    return _moduleCard(module, index);
                  }),
                  const SizedBox(height: 24),
                  if (_modulesValides == _modules.length && _modules.isNotEmpty)
                    _certificationBanner(),
                ],
              ),
            ),
    );
  }

  // ===========================================================================
  // HEADER
  // ===========================================================================

  // ===========================================================================
  // FORMATION EN GROUPE (cohortes, seances, inscription)
  // ===========================================================================
  String _fmtDate(dynamic v) {
    final d = DateTime.tryParse('${v ?? ''}');
    if (d == null) return 'date à fixer';
    final l = d.toLocal();
    String deux(int n) => n.toString().padLeft(2, '0');
    const jours = ['lundi', 'mardi', 'mercredi', 'jeudi', 'vendredi', 'samedi', 'dimanche'];
    return '${jours[l.weekday - 1]} ${deux(l.day)}/${deux(l.month)}/${l.year} à ${deux(l.hour)}:${deux(l.minute)}';
  }

  void _toast(String msg, {bool rouge = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      backgroundColor: rouge ? _C.rouge : _C.nuit2,
      content: Text(msg,
          style: TextStyle(color: rouge ? _C.ivoire : _C.or, fontSize: 12)),
      duration: const Duration(seconds: 3),
    ));
  }

  Future<void> _inscrire(Map<String, dynamic> s) async {
    if (_userId == null) {
      final prefs = await SharedPreferences.getInstance();
      _userId = Supabase.instance.client.auth.currentUser?.id ??
          prefs.getString('user_id');
    }
    if (_userId == null) {
      _toast('Connecte-toi ou crée ton compte pour t\'inscrire', rouge: true);
      return;
    }
    try {
      await _db.from('cursus_session_inscriptions').insert({
        'session_id': s['id'],
        'user_id': _userId,
        'statut': 'inscrit',
      });
      _toast('Inscription confirmée à ${s['nom_cohorte']} ✅');
      await _load();
    } catch (e) {
      _toast('Erreur inscription : $e', rouge: true);
    }
  }

  Widget _sessionCard(Map<String, dynamic> s) {
    final inscrit = _mesInscriptions.contains('${s['id']}');
    final seances = _seances.where((x) => x['session_id'] == s['id']).toList()
      ..sort((a, b) => (a['numero'] ?? 0).compareTo(b['numero'] ?? 0));
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _C.nuit2,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _C.teal.withOpacity(0.5), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.groups, color: _C.teal, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text('${s['nom_cohorte']}',
                    style: _serif(16, color: _C.ivoire)),
              ),
              if (inscrit)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: _C.vert.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text('INSCRIT',
                      style: TextStyle(
                          color: _C.vert,
                          fontSize: 10,
                          fontWeight: FontWeight.w900)),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
              'Une séance en groupe par module. Après chaque séance, reviens ici échanger avec le professeur IA du module et passer ton évaluation.',
              style: TextStyle(color: _C.ivoire.withOpacity(0.70), fontSize: 12, height: 1.5)),
          const SizedBox(height: 12),
          ...seances.map((x) {
            final mod = _modules.firstWhere((m) => m['id'] == x['module_id'],
                orElse: () => <String, dynamic>{});
            final lien = (x['lien_jitsi'] ?? '').toString();
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _C.nuit3,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Module ${x['numero']} · ${mod['titre'] ?? ''}',
                            style: TextStyle(
                                color: _C.ivoire,
                                fontSize: 13,
                                fontWeight: FontWeight.w700)),
                        const SizedBox(height: 3),
                        Text(_fmtDate(x['date_seance']),
                            style: TextStyle(
                                color: _C.ivoire.withOpacity(0.54), fontSize: 11)),
                      ],
                    ),
                  ),
                  if (inscrit && lien.isNotEmpty)
                    ElevatedButton.icon(
                      onPressed: () async {
                        final uri = Uri.tryParse(lien);
                        if (uri != null) {
                          await launchUrl(uri,
                              mode: LaunchMode.externalApplication);
                        }
                      },
                      icon: const Icon(Icons.video_call, size: 16),
                      label: const Text('Rejoindre',
                          style: TextStyle(
                              fontWeight: FontWeight.w900, fontSize: 12)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _C.teal,
                        foregroundColor: _C.ivoire,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                    )
                  else if (inscrit)
                    Text('Lien à venir',
                        style: TextStyle(color: _C.or, fontSize: 11)),
                ],
              ),
            );
          }),
          if (!inscrit) ...[
            const SizedBox(height: 4),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => _inscrire(s),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _C.vert,
                  foregroundColor: _C.ivoire,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('S\'INSCRIRE À CETTE COHORTE',
                    style:
                        TextStyle(fontWeight: FontWeight.w900, fontSize: 13)),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _header() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [_C.violet, Color(0xFF4A2E5C)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: _C.ivoire.withOpacity(0.24),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.book, color: _C.ivoire, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${_cursus['ecole_code'] ?? 'CURSUS'}',
                      style: TextStyle(
                        color: _C.ivoire.withOpacity(0.70),
                        fontSize: 10,
                        letterSpacing: 2,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '${_cursus['nom'] ?? ''}',
                      style: _serif(22,
                          color: _C.ivoire, weight: FontWeight.w900),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_cursus['description'] != null)
            Text(
              '${_cursus['description']}',
              style: TextStyle(
                  color: _C.ivoire.withOpacity(0.70), fontSize: 12, height: 1.5),
            ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _badge(Icons.schedule, '${_cursus['duree_semaines'] ?? 4} sem.',
                  _C.ivoire),
              _badge(Icons.book, '${_modules.length} modules', _C.ivoire),
              if (_cursus['prix_fcfa'] == 0)
                _badge(Icons.money_off, 'GRATUIT', _C.vert)
              else
                _badge(Icons.money, '${_cursus['prix_fcfa']} FCFA',
                    _C.orClair),
            ],
          ),
        ],
      ),
    );
  }

  Widget _badge(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: _C.ivoire.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 13),
          const SizedBox(width: 5),
          Text(label,
              style: TextStyle(
                  color: color,
                  fontSize: 11,
                  fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _sectionTitle(String text) {
    return Text(
      text,
      style: TextStyle(
        color: _C.or,
        fontSize: 12,
        letterSpacing: 2,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  // ===========================================================================
  // PROGRESSION
  // ===========================================================================
  Widget _progressionCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _C.nuit3,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _C.or.withOpacity(0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.trending_up, color: _C.or, size: 20),
              const SizedBox(width: 8),
              Text('Ma progression', style: _serif(15)),
              const Spacer(),
              Text('$_modulesValides / ${_modules.length}',
                  style: _serif(18, color: _C.or)),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: _progressionCursus,
              minHeight: 10,
              backgroundColor: _C.ivoire.withOpacity(0.10),
              valueColor: AlwaysStoppedAnimation(_C.or),
            ),
          ),
          const SizedBox(height: 8),
          Text('${(_progressionCursus * 100).round()}% complété',
              style:
                  TextStyle(color: _C.ivoire.withOpacity(0.54), fontSize: 11)),
        ],
      ),
    );
  }

  // ===========================================================================
  // CARTE MODULE
  // ===========================================================================
  Widget _moduleCard(Map<String, dynamic> m, int index) {
    final numero = m['numero'] ?? index + 1;
    final titre = m['titre'] ?? 'Module $numero';
    final sousTitre = m['sous_titre'] ?? '';
    final duree = m['duree_heures'] ?? 0;
    final statut = _statutModule(index);

    final estVerrouille = statut == -1;
    final estEnCours = statut == 1;
    final estValide = statut >= 2;

    final moduleId = m['id']?.toString();
    final prog = moduleId != null ? _progress[moduleId] : null;
    final score = prog?['score_obtenu'];

    Color borderColor;
    if (estValide) {
      borderColor = _C.vert;
    } else if (estEnCours) {
      borderColor = _C.or;
    } else if (estVerrouille) {
      borderColor = _C.ivoire.withOpacity(0.24);
    } else {
      borderColor = _C.violet;
    }

    return InkWell(
      onTap: estVerrouille
          ? () => _showLockedDialog(index)
          : () => _openModule(m),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _C.nuit2,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: borderColor, width: 2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: estVerrouille
                        ? _C.ivoire.withOpacity(0.10)
                        : (estValide ? _C.vert : borderColor),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: estVerrouille
                        ? Icon(Icons.lock,
                            color: _C.ivoire.withOpacity(0.54), size: 18)
                        : estValide
                            ? Icon(Icons.check,
                                color: _C.ivoire, size: 22)
                            : Text('$numero',
                                style: TextStyle(
                                    color: _C.ivoire,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 16)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Module $numero',
                        style: TextStyle(
                            color: estVerrouille ? _C.ivoire.withOpacity(0.38) : _C.or,
                            fontSize: 10,
                            letterSpacing: 2,
                            fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        titre,
                        style: TextStyle(
                            color: estVerrouille
                                ? _C.ivoire.withOpacity(0.54)
                                : _C.ivoire,
                            fontSize: 15,
                            fontWeight: FontWeight.w700),
                      ),
                      if (sousTitre.isNotEmpty)
                        Text(sousTitre,
                            style: TextStyle(
                                color: _C.ivoire.withOpacity(0.54), fontSize: 11)),
                    ],
                  ),
                ),
                if (estValide)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: _C.vert.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      score != null ? '$score%' : 'VALIDÉ',
                      style: TextStyle(
                          color: _C.vert,
                          fontSize: 10,
                          fontWeight: FontWeight.w900),
                    ),
                  )
                else if (estEnCours)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: _C.or.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text('EN COURS',
                        style: TextStyle(
                            color: _C.or,
                            fontSize: 10,
                            fontWeight: FontWeight.w900)),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(Icons.schedule, color: _C.ivoire.withOpacity(0.38), size: 12),
                const SizedBox(width: 4),
                Text('$duree h',
                    style: TextStyle(
                        color: _C.ivoire.withOpacity(0.54), fontSize: 11)),
                const Spacer(),
                if (!estVerrouille)
                  Row(
                    children: [
                      Text(
                        estValide
                            ? 'REVOIR'
                            : (estEnCours ? 'CONTINUER' : 'COMMENCER'),
                        style: TextStyle(
                            color: borderColor,
                            fontSize: 10,
                            fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(width: 4),
                      Icon(Icons.arrow_forward,
                          color: borderColor, size: 14),
                    ],
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ===========================================================================
  // BANNIÈRE CERTIFICATION
  // ===========================================================================
  Widget _certificationBanner() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [_C.vert, Color(0xFF0F4A2F)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Icon(Icons.workspace_premium, color: _C.ivoire, size: 48),
          const SizedBox(height: 10),
          Text('Félicitations !',
              style: _serif(22, color: _C.ivoire,
                  weight: FontWeight.w900)),
          const SizedBox(height: 6),
          Text(
            'Tu as validé les 5 premiers modules du Parcours Neurocitoyen.',
            textAlign: TextAlign.center,
            style: TextStyle(
                color: _C.ivoire.withOpacity(0.70), fontSize: 13, height: 1.5),
          ),
          const SizedBox(height: 12),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () => GoRouter.of(context).go('/certificats'),
            icon: const Icon(Icons.workspace_premium, size: 18),
            label: const Text('Voir mon certificat'),
            style: ElevatedButton.styleFrom(backgroundColor: _C.ivoire, foregroundColor: Color(0xFF0F4A2F)),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => GoRouter.of(context).go('/universite'),
            icon: const Icon(Icons.groups, size: 18),
            label: const Text('Continuer - Etapes 6 et 7 : Ecole de l\'Entrepreneuriat Collectif'),
            style: OutlinedButton.styleFrom(foregroundColor: _C.ivoire, side: BorderSide(color: _C.ivoire)),
          ),
          const SizedBox(height: 12),
          if (_cursus['certification_titre'] != null)
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: _C.ivoire.withOpacity(0.24),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${_cursus['certification_titre']}',
                style: TextStyle(
                    color: _C.ivoire,
                    fontSize: 12,
                    fontWeight: FontWeight.bold),
              ),
            ),
        ],
      ),
    );
  }

  // ===========================================================================
  // DIALOG VERROUILLÉ
  // ===========================================================================
  void _showLockedDialog(int index) {
    final prevTitre = index > 0 ? _modules[index - 1]['titre'] : '';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _C.nuit2,
        title: Row(
          children: [
            Icon(Icons.lock, color: _C.or, size: 22),
            const SizedBox(width: 10),
            Text('Module verrouillé',
                style: _serif(16, color: _C.ivoire)),
          ],
        ),
        content: Text(
          'Tu dois d\'abord valider le module précédent : "$prevTitre".\n\nLe seuil de validation est de 85%.',
          style: TextStyle(
              color: _C.ivoire.withOpacity(0.70), fontSize: 13, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('OK',
                style: TextStyle(color: _C.or)),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // NAVIGATION
  // ===========================================================================
  void _openModule(Map<String, dynamic> m) {
    Navigator.of(context)
        .push(
          MaterialPageRoute(
            builder: (_) => ModuleDetailUserScreen(
              module: m,
              cursusId: _cursus['id'],
            ),
          ),
        )
        .then((_) => _load());
  }
}