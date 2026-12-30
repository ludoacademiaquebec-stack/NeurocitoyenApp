import 'dart:math';
import '../../core/app_theme_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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

class AdminCursusDetailScreen extends StatefulWidget {
  final Map<String, dynamic> cursus;
  const AdminCursusDetailScreen({super.key, required this.cursus});

  @override
  State<AdminCursusDetailScreen> createState() =>
      _AdminCursusDetailScreenState();
}

class _AdminCursusDetailScreenState extends State<AdminCursusDetailScreen>
    with TickerProviderStateMixin {
  late final TabController _tabCtrl;
  bool _loading = true;

  late Map<String, dynamic> _cursus;
  List<Map<String, dynamic>> _modules = [];
  List<Map<String, dynamic>> _ressources = [];
  List<Map<String, dynamic>> _evaluations = [];
  List<Map<String, dynamic>> _sessions = [];
  List<Map<String, dynamic>> _conditions = [];
  List<Map<String, dynamic>> _seances = [];
  List<Map<String, dynamic>> _inscriptions = [];

  SupabaseClient get _db => Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    _cursus = Map<String, dynamic>.from(widget.cursus);
    _tabCtrl = TabController(length: 5, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final cid = _cursus['id'];

      final c = await _db
          .from('cursus')
          .select()
          .eq('id', cid)
          .maybeSingle();
      if (c != null) _cursus = c;

      final modules = await _db
          .from('cursus_modules')
          .select()
          .eq('cursus_id', cid)
          .order('numero');
      final ressources = await _db
          .from('cursus_ressources')
          .select()
          .eq('cursus_id', cid)
          .order('ordre');
      final evaluations = await _db
          .from('cursus_evaluations')
          .select()
          .eq('cursus_id', cid)
          .order('ordre');
      final sessions = await _db
          .from('cursus_sessions')
          .select()
          .eq('cursus_id', cid)
          .order('date_debut', ascending: false);
      final seances = await _db
          .from('cursus_session_seances')
          .select()
          .order('numero');
      final inscriptions = await _db
          .from('cursus_session_inscriptions')
          .select()
          .order('created_at');
      final conditions = await _db
          .from('cursus_conditions')
          .select()
          .eq('cursus_id', cid)
          .order('ordre');

      setState(() {
        _modules = List<Map<String, dynamic>>.from(modules);
        _ressources = List<Map<String, dynamic>>.from(ressources);
        _evaluations = List<Map<String, dynamic>>.from(evaluations);
        _sessions = List<Map<String, dynamic>>.from(sessions);
        _conditions = List<Map<String, dynamic>>.from(conditions);
        _seances = List<Map<String, dynamic>>.from(seances);
        _inscriptions = List<Map<String, dynamic>>.from(inscriptions);
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
      _toast('Erreur : $e', rouge: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _C.nuit,
      appBar: AppBar(
        backgroundColor: _C.nuit2,
        title: Text(
          '${_cursus['ecole_code'] ?? ''} · ${_cursus['nom'] ?? ''}',
          style: const TextStyle(fontSize: 13),
          overflow: TextOverflow.ellipsis,
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: _C.or),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh, color: _C.or),
            onPressed: _load,
            tooltip: 'Rafraîchir',
          ),
        ],
        bottom: TabBar(
          controller: _tabCtrl,
          isScrollable: true,
          indicatorColor: _C.or,
          labelColor: _C.or,
          unselectedLabelColor: _C.ivoire.withOpacity(0.54),
          labelStyle: const TextStyle(
              fontSize: 11, fontWeight: FontWeight.bold),
          tabs: [
            Tab(text: 'Infos', icon: const Icon(Icons.info, size: 16)),
            Tab(
                text: 'Modules (${_modules.length})',
                icon: const Icon(Icons.book, size: 16)),
            Tab(
                text: 'Ressources (${_ressources.length})',
                icon: const Icon(Icons.attach_file, size: 16)),
            Tab(
                text: 'Évaluations (${_evaluations.length})',
                icon: const Icon(Icons.quiz, size: 16)),
            Tab(
                text: 'Sessions (${_sessions.length})',
                icon: const Icon(Icons.calendar_today, size: 16)),
          ],
        ),
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: _C.or))
          : TabBarView(
              controller: _tabCtrl,
              children: [
                _tabInfos(),
                _tabModules(),
                _tabRessources(),
                _tabEvaluations(),
                _tabSessions(),
              ],
            ),
    );
  }

  // ===========================================================================
  // TAB 1 : INFOS
  // ===========================================================================
  Widget _tabInfos() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _infoCard('Nom', '${_cursus['nom'] ?? ''}', Icons.title, _C.or),
        _infoCard('École', '${_cursus['ecole_code'] ?? ''}', Icons.school, _C.teal),
        _infoCard('Sous-titre', '${_cursus['sous_titre'] ?? ''}',
            Icons.subtitles, _C.or),
        _infoCard('Domaine', '${_cursus['domaine'] ?? ''}', Icons.category, _C.violet),
        _infoCard('Description', '${_cursus['description'] ?? ''}',
            Icons.description, _C.or),
        _infoCard('Prix', '${_cursus['prix_fcfa'] ?? 0} FCFA', Icons.money, _C.vert),
        _infoCard('Durée',
            '${_cursus['duree_semaines'] ?? 0} sem. (${_cursus['duree_mois'] ?? 0} mois)',
            Icons.schedule, _C.or),
        _infoCard('Niveau', '${_cursus['niveau'] ?? 'avance'}',
            Icons.trending_up, _C.violet),
        _infoCard('Modalité', '${_cursus['modalite'] ?? 'presentiel'}',
            Icons.location_on, _C.teal),
        _infoCard('Nombre de modules', '${_cursus['nombre_modules'] ?? 0}',
            Icons.format_list_numbered, _C.or),
        _infoCard('Coach IA', '${_cursus['coach_ia_nom'] ?? '—'}',
            Icons.smart_toy, _C.violet),
        _infoCard('Certification', '${_cursus['certification_titre'] ?? ''}',
            Icons.workspace_premium, _C.or),
        _infoCard('Organisme certifiant',
            '${_cursus['certification_organisme'] ?? ''}', Icons.verified, _C.vert),
        _infoCard('Validité', '${_cursus['certification_validite'] ?? ''}',
            Icons.timer, _C.or),
        const SizedBox(height: 20),
        _sectionTitle('CONDITIONS D\'INSCRIPTION'),
        const SizedBox(height: 10),
        ..._conditions.map(_conditionTile),
        const SizedBox(height: 12),
        _actionBtn(Icons.add_circle, 'Nouvelle condition', _C.vert,
            () => _editCondition(null)),
        const SizedBox(height: 20),
        _actionBtn(Icons.edit, 'Éditer les infos du cursus', _C.or,
            () => _editCursus()),
      ],
    );
  }

  Widget _infoCard(String label, String value, IconData icon, Color color) {
    if (value.isEmpty) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _C.nuit2,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: TextStyle(
                        color: _C.ivoire.withOpacity(0.54), fontSize: 10)),
                const SizedBox(height: 2),
                Text(value,
                    style: TextStyle(
                        color: _C.ivoire,
                        fontSize: 13,
                        fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String text) {
    return Text(
      text,
      style: TextStyle(
        color: _C.or,
        fontSize: 11,
        letterSpacing: 2,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _conditionTile(Map<String, dynamic> c) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: _C.nuit2,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _C.ivoire.withOpacity(0.12)),
      ),
      child: Row(
        children: [
          Icon(
            c['obligatoire'] == true ? Icons.check_circle : Icons.info,
            color: c['obligatoire'] == true ? _C.vert : _C.ivoire.withOpacity(0.54),
            size: 16,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${c['titre']}',
                    style: TextStyle(
                        color: _C.ivoire,
                        fontSize: 12,
                        fontWeight: FontWeight.w700)),
                if (c['description'] != null)
                  Text('${c['description']}',
                      style: TextStyle(
                          color: _C.ivoire.withOpacity(0.54), fontSize: 11)),
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.edit, color: _C.or, size: 16),
            onPressed: () => _editCondition(c),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
          const SizedBox(width: 6),
          IconButton(
            icon: Icon(Icons.delete, color: _C.rouge, size: 16),
            onPressed: () => _deleteCondition(c),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // TAB 2 : MODULES
  // ===========================================================================
  Widget _tabModules() {
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _modules.length + 1,
      itemBuilder: (c, i) {
        if (i == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _actionBtn(Icons.add_circle, 'Nouveau module', _C.vert,
                () => _editModule(null)),
          );
        }
        final m = _modules[i - 1];
        final ressModule = _ressources
            .where((r) => r['module_id'] == m['id'])
            .length;
        final evalModule = _evaluations
            .where((e) => e['module_id'] == m['id'])
            .length;

        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _C.nuit2,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: _C.or.withOpacity(0.3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: _C.or.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'Module ${m['numero']}',
                      style: TextStyle(
                          color: _C.or,
                          fontSize: 11,
                          fontWeight: FontWeight.w900),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${m['duree_heures'] ?? 0} h',
                    style: TextStyle(
                        color: _C.orClair,
                        fontSize: 11,
                        fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text('${m['titre']}',
                  style: TextStyle(
                      color: _C.ivoire,
                      fontSize: 15,
                      fontWeight: FontWeight.w700)),
              if (m['sous_titre'] != null && '${m['sous_titre']}'.isNotEmpty)
                Text('${m['sous_titre']}',
                    style: TextStyle(
                        color: _C.ivoire.withOpacity(0.54), fontSize: 11)),
              if (m['description'] != null &&
                  '${m['description']}'.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text('${m['description']}',
                    style: TextStyle(
                        color: _C.ivoire.withOpacity(0.70), fontSize: 12, height: 1.4),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis),
              ],
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _chipBadge('$ressModule ressources', _C.teal),
                  _chipBadge('$evalModule éval.', _C.violet),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _actionBtn(Icons.edit, 'Éditer', _C.or,
                      () => _editModule(m)),
                  const SizedBox(width: 6),
                  _actionBtn(Icons.delete, 'Suppr.', _C.rouge,
                      () => _deleteModule(m)),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _chipBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Text(text,
          style: TextStyle(
              color: color, fontSize: 10, fontWeight: FontWeight.w600)),
    );
  }

  // ===========================================================================
  // TAB 3 : RESSOURCES
  // ===========================================================================
  Widget _tabRessources() {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        _actionBtn(Icons.add_circle, 'Nouvelle ressource', _C.vert,
            () => _editRessource(null)),
        const SizedBox(height: 12),
        if (_ressources.isEmpty)
          Center(
            child: Padding(
              padding: EdgeInsets.all(40),
              child: Text('Aucune ressource',
                  style: TextStyle(color: _C.ivoire.withOpacity(0.54), fontSize: 13)),
            ),
          )
        else
          ..._ressources.map(_ressourceTile),
      ],
    );
  }

  Widget _ressourceTile(Map<String, dynamic> r) {
    final type = '${r['type']}';
    IconData icon;
    Color color;
    switch (type) {
      case 'video':
        icon = Icons.play_circle;
        color = _C.rouge;
        break;
      case 'pdf':
        icon = Icons.picture_as_pdf;
        color = _C.or;
        break;
      case 'audio':
        icon = Icons.headphones;
        color = _C.violet;
        break;
      default:
        icon = Icons.link;
        color = _C.vert;
    }

    final module = _modules.firstWhere(
      (m) => m['id'] == r['module_id'],
      orElse: () => {},
    );
    final moduleLabel =
        module.isNotEmpty ? 'Module ${module['numero']}' : 'Général';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _C.nuit2,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${r['titre']}',
                    style: TextStyle(
                        color: _C.ivoire,
                        fontSize: 13,
                        fontWeight: FontWeight.w700)),
                Text('$type · $moduleLabel',
                    style: TextStyle(
                        color: _C.ivoire.withOpacity(0.54), fontSize: 10)),
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.edit, color: _C.or, size: 16),
            onPressed: () => _editRessource(r),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
          const SizedBox(width: 6),
          IconButton(
            icon: Icon(Icons.delete, color: _C.rouge, size: 16),
            onPressed: () => _deleteRessource(r),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // TAB 4 : ÉVALUATIONS
  // ===========================================================================
  Widget _tabEvaluations() {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        _actionBtn(Icons.add_circle, 'Nouvelle évaluation', _C.vert,
            () => _editEvaluation(null)),
        const SizedBox(height: 12),
        if (_evaluations.isEmpty)
          Center(
            child: Padding(
              padding: EdgeInsets.all(40),
              child: Text('Aucune évaluation',
                  style: TextStyle(color: _C.ivoire.withOpacity(0.54), fontSize: 13)),
            ),
          )
        else
          ..._evaluations.map(_evaluationTile),
      ],
    );
  }

  Widget _evaluationTile(Map<String, dynamic> e) {
    final module = _modules.firstWhere(
      (m) => m['id'] == e['module_id'],
      orElse: () => {},
    );
    final moduleLabel =
        module.isNotEmpty ? 'Module ${module['numero']}' : 'Général';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _C.nuit2,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _C.violet.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.quiz, color: _C.violet, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text('${e['titre']}',
                    style: TextStyle(
                        color: _C.ivoire,
                        fontSize: 13,
                        fontWeight: FontWeight.w700)),
              ),
              Text('${e['type']}',
                  style: TextStyle(
                      color: _C.violet,
                      fontSize: 10,
                      fontWeight: FontWeight.w900)),
            ],
          ),
          const SizedBox(height: 6),
          Text(
              '$moduleLabel · ${e['duree_minutes']} min · Seuil ${e['seuil_reussite']}%',
              style: TextStyle(color: _C.ivoire.withOpacity(0.54), fontSize: 10)),
          const SizedBox(height: 10),
          Row(
            children: [
              _actionBtn(Icons.edit, 'Éditer', _C.or,
                  () => _editEvaluation(e)),
              const SizedBox(width: 6),
              _actionBtn(Icons.delete, 'Suppr.', _C.rouge,
                  () => _deleteEvaluation(e)),
            ],
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // TAB 5 : SESSIONS
  // ===========================================================================
  Widget _tabSessions() {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        _actionBtn(Icons.add_circle, 'Nouvelle session', _C.vert,
            () => _editSession(null)),
        const SizedBox(height: 12),
        if (_sessions.isEmpty)
          Center(
            child: Padding(
              padding: EdgeInsets.all(40),
              child: Text('Aucune session',
                  style: TextStyle(color: _C.ivoire.withOpacity(0.54), fontSize: 13)),
            ),
          )
        else
          ..._sessions.map(_sessionTile),
      ],
    );
  }

  Widget _sessionTile(Map<String, dynamic> s) {
    final statut = '${s['statut']}';
    Color color;
    switch (statut) {
      case 'ouvert':
        color = _C.vert;
        break;
      case 'complet':
        color = _C.rouge;
        break;
      case 'en_cours':
        color = _C.or;
        break;
      case 'termine':
        color = _C.ivoire.withOpacity(0.54);
        break;
      case 'annule':
        color = _C.rouge;
        break;
      default:
        color = _C.violet;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _C.nuit2,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('${s['nom_cohorte']}',
                    style: TextStyle(
                        color: _C.ivoire,
                        fontSize: 14,
                        fontWeight: FontWeight.w700)),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(statut.toUpperCase(),
                    style: TextStyle(
                        color: color,
                        fontSize: 10,
                        fontWeight: FontWeight.w900)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.calendar_today,
                  color: _C.ivoire.withOpacity(0.38), size: 12),
              const SizedBox(width: 4),
              Text(
                  '${s['date_debut']?.toString().substring(0, 10) ?? ''} → ${s['date_fin']?.toString().substring(0, 10) ?? ''}',
                  style: TextStyle(color: _C.ivoire.withOpacity(0.54), fontSize: 11)),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(Icons.people, color: _C.ivoire.withOpacity(0.38), size: 12),
              const SizedBox(width: 4),
              Text(
                  '${s['places_restantes'] ?? 0} / ${s['places_max'] ?? 0} places · ${s['rythme'] ?? 'soir'}',
                  style: TextStyle(color: _C.ivoire.withOpacity(0.54), fontSize: 11)),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _actionBtn(Icons.mail_outline, 'Inviter', _C.vert,
                  () => _inviter(s)),
              _actionBtn(Icons.edit, 'Éditer', _C.or,
                  () => _editSession(s)),
              _actionBtn(Icons.delete, 'Suppr.', _C.rouge,
                  () => _deleteSession(s)),
              _actionBtn(Icons.video_call, 'Séances', _C.teal,
                  () => _voirSeances(s)),
              _actionBtn(
                  Icons.people,
                  'Inscrits (${_inscriptions.where((i) => i['session_id'] == s['id']).length})',
                  _C.violet,
                  () => _voirInscrits(s)),
            ],
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // HELPERS
  // ===========================================================================
  Widget _actionBtn(
      IconData icon, String label, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: color.withOpacity(0.4)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 13),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showFormDialog({
    required String title,
    required List<Widget> fields,
    required Future<void> Function() onSubmit,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _C.nuit2,
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
        contentPadding: const EdgeInsets.all(20),
        title: Text(title, style: _serif(16, color: _C.ivoire)),
        content: SizedBox(
          width: 550,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: fields,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Annuler',
                style: TextStyle(color: _C.ivoire.withOpacity(0.54))),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await onSubmit();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _C.or,
              foregroundColor: Colors.black,
            ),
            child: const Text('Enregistrer',
                style: TextStyle(fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }

  Widget _formField(
    String label,
    TextEditingController ctrl, {
    TextInputType? keyboardType,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: TextStyle(
                  color: _C.ivoire.withOpacity(0.54), fontSize: 11)),
          const SizedBox(height: 6),
          TextField(
            controller: ctrl,
            keyboardType: keyboardType,
            maxLines: maxLines,
            style: TextStyle(color: _C.ivoire, fontSize: 13),
            decoration: InputDecoration(
              filled: true,
              fillColor: _C.nuit3,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 10),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dropdownFormField(
    String label,
    String? value,
    List<DropdownMenuItem<String>> items,
    Function(String?) onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: TextStyle(
                  color: _C.ivoire.withOpacity(0.54), fontSize: 11)),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            value: value,
            dropdownColor: _C.nuit3,
            style: TextStyle(color: _C.ivoire, fontSize: 13),
            decoration: InputDecoration(
              filled: true,
              fillColor: _C.nuit3,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 10),
            ),
            items: items,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Future<void> _save(
    String table,
    dynamic id,
    Map<String, dynamic> data,
    bool isNew,
    String label,
  ) async {
    try {
      if (isNew) {
        await _db.from(table).insert(data);
        await _logEdit(table, null, 'insert', null, data);
        _toast('$label créé ✅');
      } else {
        await _db.from(table).update(data).eq('id', id);
        await _logEdit(table, id, 'update', null, data);
        _toast('$label mis à jour ✅');
      }
      await _load();
    } catch (e) {
      _toast('Erreur : $e', rouge: true);
    }
  }

  void _confirmDelete(String table, dynamic id, String label) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _C.nuit2,
        title: Text('Supprimer ce $label ?',
            style: _serif(16, color: _C.ivoire)),
        content: Text(
          'Cette action est IRRÉVERSIBLE.',
          style: TextStyle(color: _C.ivoire.withOpacity(0.70), fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Annuler',
                style: TextStyle(color: _C.ivoire.withOpacity(0.54))),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await _db.from(table).delete().eq('id', id);
                await _logEdit(table, id, 'delete', {'id': id}, null);
                await _load();
                _toast('$label supprimé');
              } catch (e) {
                _toast('Erreur : $e', rouge: true);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _C.rouge,
              foregroundColor: _C.ivoire,
            ),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }

  Future<void> _logEdit(
    String table,
    dynamic rowId,
    String action,
    Map<String, dynamic>? oldData,
    Map<String, dynamic>? newData,
  ) async {
    try {
      await _db.from('edit_log').insert({
        'table_name': table,
        'row_id': rowId,
        'user_id': _db.auth.currentUser?.id,
        'action': action,
        'old_data': oldData,
        'new_data': newData,
        'user_email': _db.auth.currentUser?.email,
      });
    } catch (_) {}
  }

  void _toast(String msg, {bool rouge = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      backgroundColor: rouge ? _C.rouge : _C.ivoire,
      content: Text(msg,
          style: TextStyle(
              color: _C.nuit, fontSize: 13, fontWeight: FontWeight.w600)),
      duration: const Duration(seconds: 6),
    ));
  }

  // ===========================================================================
  // FORMULAIRE CURSUS (Infos)
  // ===========================================================================
  void _editCursus() {
    final nomCtrl = TextEditingController(text: '${_cursus['nom']}');
    final sousTitreCtrl =
        TextEditingController(text: '${_cursus['sous_titre'] ?? ''}');
    final domaineCtrl =
        TextEditingController(text: '${_cursus['domaine'] ?? ''}');
    final descCtrl =
        TextEditingController(text: '${_cursus['description'] ?? ''}');
    final prixCtrl =
        TextEditingController(text: '${_cursus['prix_fcfa'] ?? 0}');
    final dureeCtrl =
        TextEditingController(text: '${_cursus['duree_semaines'] ?? 0}');
    final dureeMoisCtrl =
        TextEditingController(text: '${_cursus['duree_mois'] ?? 0}');
    final niveauCtrl =
        TextEditingController(text: '${_cursus['niveau'] ?? 'avance'}');
    final modaliteCtrl =
        TextEditingController(text: '${_cursus['modalite'] ?? 'presentiel'}');
    final coachCtrl =
        TextEditingController(text: '${_cursus['coach_ia_nom'] ?? ''}');
    final certTitreCtrl = TextEditingController(
        text: '${_cursus['certification_titre'] ?? ''}');
    final certOrgCtrl = TextEditingController(
        text: '${_cursus['certification_organisme'] ?? ''}');
    final certValidCtrl = TextEditingController(
        text: '${_cursus['certification_validite'] ?? ''}');

    _showFormDialog(
      title: 'Éditer le cursus',
      fields: [
        _formField('Nom', nomCtrl),
        _formField('Sous-titre', sousTitreCtrl),
        _formField('Domaine', domaineCtrl),
        _formField('Description', descCtrl, maxLines: 3),
        _formField('Prix (FCFA)', prixCtrl, keyboardType: TextInputType.number),
        _formField('Durée (semaines)', dureeCtrl,
            keyboardType: TextInputType.number),
        _formField('Durée (mois)', dureeMoisCtrl,
            keyboardType: TextInputType.number),
        _formField('Niveau', niveauCtrl),
        _formField('Modalité', modaliteCtrl),
        _formField('Coach IA', coachCtrl),
        _formField('Certification (titre)', certTitreCtrl),
        _formField('Certification (organisme)', certOrgCtrl),
        _formField('Certification (validité)', certValidCtrl),
      ],
      onSubmit: () async {
        final data = {
          'nom': nomCtrl.text.trim(),
          'sous_titre': sousTitreCtrl.text.trim(),
          'domaine': domaineCtrl.text.trim(),
          'description': descCtrl.text.trim(),
          'prix_fcfa': int.tryParse(prixCtrl.text) ?? 0,
          'duree_semaines': int.tryParse(dureeCtrl.text) ?? 0,
          'duree_mois': int.tryParse(dureeMoisCtrl.text) ?? 0,
          'niveau': niveauCtrl.text.trim(),
          'modalite': modaliteCtrl.text.trim(),
          'coach_ia_nom': coachCtrl.text.trim(),
          'certification_titre': certTitreCtrl.text.trim(),
          'certification_organisme': certOrgCtrl.text.trim(),
          'certification_validite': certValidCtrl.text.trim(),
        };
        await _save('cursus', _cursus['id'], data, false, 'Cursus');
      },
    );
  }

  // ===========================================================================
  // FORMULAIRE MODULE
  // ===========================================================================
  void _editModule(Map<String, dynamic>? m) {
    final isNew = m == null;
    final numCtrl = TextEditingController(
        text: isNew ? '${_modules.length + 1}' : '${m['numero']}');
    final titreCtrl = TextEditingController(text: isNew ? '' : '${m['titre']}');
    final sousTitreCtrl =
        TextEditingController(text: isNew ? '' : '${m['sous_titre'] ?? ''}');
    final descCtrl =
        TextEditingController(text: isNew ? '' : '${m['description'] ?? ''}');
    final contenuCtrl =
        TextEditingController(text: isNew ? '' : '${m['contenu_texte'] ?? ''}');
    final dureeCtrl =
        TextEditingController(text: isNew ? '20' : '${m['duree_heures'] ?? 20}');
    final iaRefCtrl = TextEditingController(
        text: isNew ? '' : '${m['ia_contenu_reference'] ?? ''}');
    final iaPromptCtrl = TextEditingController(
        text: isNew ? '' : '${m['ia_prompt_systeme'] ?? ''}');
    final iaNbCtrl = TextEditingController(
        text: isNew ? '5' : '${m['ia_nb_questions'] ?? 5}');
    final iaSeuilCtrl = TextEditingController(
        text: isNew ? '70' : '${m['ia_seuil'] ?? 70}');
    String lignes(dynamic v) =>
        v is List ? v.map((e) => '$e').join('\n') : '';
    final objectifsCtrl =
        TextEditingController(text: isNew ? '' : lignes(m['objectifs']));
    final iaObjectifsCtrl =
        TextEditingController(text: isNew ? '' : lignes(m['ia_objectifs']));
    final iaLangueCtrl = TextEditingController(
        text: isNew ? 'fr' : '${m['ia_langue'] ?? 'fr'}');
    final iaTempCtrl = TextEditingController(
        text: isNew ? '0.7' : '${m['ia_temperature'] ?? 0.7}');
    final ordreCtrl = TextEditingController(
        text: isNew ? '${_modules.length + 1}' : '${m['ordre'] ?? m['numero']}');
    final actifCtrl = TextEditingController(
        text: isNew || m['actif'] == true ? 'oui' : 'non');

    _showFormDialog(
      title: isNew ? 'Nouveau module' : 'Éditer le module',
      fields: [
        _formField('Numéro', numCtrl, keyboardType: TextInputType.number),
        _formField('Titre', titreCtrl),
        _formField('Sous-titre', sousTitreCtrl),
        _formField('Description', descCtrl, maxLines: 3),
        _formField('Contenu du cours (court, affiché)', contenuCtrl, maxLines: 8),
        _formField('Contenu de référence du prof IA', iaRefCtrl, maxLines: 10),
        _formField('Prompt système du prof IA (contenu volumineux)',
            iaPromptCtrl, maxLines: 16),
        _formField('Questions IA (nombre)', iaNbCtrl,
            keyboardType: TextInputType.number),
        _formField('Seuil de validation IA (%)', iaSeuilCtrl,
            keyboardType: TextInputType.number),
        _formField('Objectifs affichés (un par ligne)', objectifsCtrl,
            maxLines: 5),
        _formField('Objectifs du prof IA (un par ligne)', iaObjectifsCtrl,
            maxLines: 5),
        _formField('Langue du prof IA (fr, en...)', iaLangueCtrl),
        _formField('Température IA (0 à 1)', iaTempCtrl,
            keyboardType: TextInputType.number),
        _formField('Ordre d’affichage', ordreCtrl,
            keyboardType: TextInputType.number),
        _formField('Module actif (oui / non)', actifCtrl),
        _formField('Durée (heures)', dureeCtrl,
            keyboardType: TextInputType.number),
      ],
      onSubmit: () async {
        final data = {
          'cursus_id': _cursus['id'],
          'numero': int.tryParse(numCtrl.text) ?? 1,
          'titre': titreCtrl.text.trim(),
          'sous_titre': sousTitreCtrl.text.trim(),
          'description': descCtrl.text.trim(),
          'contenu_texte': contenuCtrl.text.trim(),
          'ia_contenu_reference': iaRefCtrl.text.trim(),
          'ia_prompt_systeme': iaPromptCtrl.text.trim(),
          'ia_nb_questions': int.tryParse(iaNbCtrl.text) ?? 5,
          'ia_seuil': int.tryParse(iaSeuilCtrl.text) ?? 70,
          'objectifs': objectifsCtrl.text
              .split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty).toList(),
          'ia_objectifs': iaObjectifsCtrl.text
              .split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty).toList(),
          'ia_langue': iaLangueCtrl.text.trim().isEmpty
              ? 'fr' : iaLangueCtrl.text.trim(),
          'ia_temperature':
              double.tryParse(iaTempCtrl.text.replaceAll(',', '.')) ?? 0.7,
          'duree_heures': double.tryParse(dureeCtrl.text) ?? 20,
          'ordre': int.tryParse(ordreCtrl.text) ??
              int.tryParse(numCtrl.text) ?? 1,
          'actif': actifCtrl.text.trim().toLowerCase() != 'non',
        };
        await _save('cursus_modules', m?['id'], data, isNew, 'Module');
      },
    );
  }

  void _deleteModule(Map<String, dynamic> m) {
    _confirmDelete('cursus_modules', m['id'], 'module');
  }

  // ===========================================================================
  // FORMULAIRE RESSOURCE
  // ===========================================================================
  void _editRessource(Map<String, dynamic>? r) {
    final isNew = r == null;
    String type = isNew ? 'video' : '${r['type']}';
    String? moduleId = isNew ? null : r['module_id'] as String?;

    final titreCtrl = TextEditingController(text: isNew ? '' : '${r['titre']}');
    final descCtrl =
        TextEditingController(text: isNew ? '' : '${r['description'] ?? ''}');
    final urlCtrl = TextEditingController(text: isNew ? '' : '${r['url'] ?? ''}');

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          backgroundColor: _C.nuit2,
          titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
          contentPadding: const EdgeInsets.all(20),
          title: Text(isNew ? 'Nouvelle ressource' : 'Éditer la ressource',
              style: _serif(16, color: _C.ivoire)),
          content: SizedBox(
            width: 550,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _dropdownFormField(
                    'Type',
                    type,
                    const [
                      DropdownMenuItem(value: 'video', child: Text('🎬 Vidéo')),
                      DropdownMenuItem(value: 'pdf', child: Text('📄 PDF')),
                      DropdownMenuItem(value: 'audio', child: Text('🎧 Audio')),
                      DropdownMenuItem(value: 'lien', child: Text('🔗 Lien')),
                    ],
                    (v) => setS(() => type = v ?? 'video'),
                  ),
                  _dropdownFormField(
                    'Module (facultatif)',
                    moduleId,
                    [
                      const DropdownMenuItem(
                          value: null, child: Text('Général')),
                      ..._modules.map((m) => DropdownMenuItem(
                            value: m['id'] as String,
                            child: Text('Module ${m['numero']} · ${m['titre']}'),
                          )),
                    ],
                    (v) => setS(() => moduleId = v),
                  ),
                  _formField('Titre', titreCtrl),
                  _formField('Description', descCtrl, maxLines: 2),
                  _formField('URL', urlCtrl),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Annuler',
                  style: TextStyle(color: _C.ivoire.withOpacity(0.54))),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(ctx);
                final data = {
                  'cursus_id': _cursus['id'],
                  'module_id': moduleId,
                  'type': type,
                  'titre': titreCtrl.text.trim(),
                  'description': descCtrl.text.trim(),
                  'url': urlCtrl.text.trim(),
                  'ordre': 99,
                  'actif': true,
                };
                await _save('cursus_ressources', r?['id'], data, isNew,
                    'Ressource');
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: _C.or,
                foregroundColor: Colors.black,
              ),
              child: const Text('Enregistrer',
                  style: TextStyle(fontWeight: FontWeight.w900)),
            ),
          ],
        ),
      ),
    );
  }

  void _deleteRessource(Map<String, dynamic> r) {
    _confirmDelete('cursus_ressources', r['id'], 'ressource');
  }

  // ===========================================================================
  // FORMULAIRE ÉVALUATION
  // ===========================================================================
  void _editEvaluation(Map<String, dynamic>? e) {
    final isNew = e == null;
    String type = isNew ? 'quiz' : '${e['type']}';
    String? moduleId = isNew ? null : e['module_id'] as String?;

    final titreCtrl = TextEditingController(text: isNew ? '' : '${e['titre']}');
    final descCtrl =
        TextEditingController(text: isNew ? '' : '${e['description'] ?? ''}');
    final dureeCtrl =
        TextEditingController(text: isNew ? '30' : '${e['duree_minutes'] ?? 30}');
    final seuilCtrl =
        TextEditingController(text: isNew ? '70' : '${e['seuil_reussite'] ?? 70}');

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          backgroundColor: _C.nuit2,
          titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
          contentPadding: const EdgeInsets.all(20),
          title: Text(
              isNew ? 'Nouvelle évaluation' : 'Éditer l\'évaluation',
              style: _serif(16, color: _C.ivoire)),
          content: SizedBox(
            width: 550,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _dropdownFormField(
                    'Type',
                    type,
                    const [
                      DropdownMenuItem(value: 'quiz', child: Text('📝 Quiz')),
                      DropdownMenuItem(
                          value: 'examen', child: Text('📋 Examen')),
                      DropdownMenuItem(
                          value: 'projet', child: Text('📁 Projet')),
                      DropdownMenuItem(value: 'oral', child: Text('🎤 Oral')),
                    ],
                    (v) => setS(() => type = v ?? 'quiz'),
                  ),
                  _dropdownFormField(
                    'Module (facultatif)',
                    moduleId,
                    [
                      const DropdownMenuItem(
                          value: null, child: Text('Général')),
                      ..._modules.map((m) => DropdownMenuItem(
                            value: m['id'] as String,
                            child: Text('Module ${m['numero']} · ${m['titre']}'),
                          )),
                    ],
                    (v) => setS(() => moduleId = v),
                  ),
                  _formField('Titre', titreCtrl),
                  _formField('Description', descCtrl, maxLines: 2),
                  _formField('Durée (min)', dureeCtrl,
                      keyboardType: TextInputType.number),
                  _formField('Seuil (%)', seuilCtrl,
                      keyboardType: TextInputType.number),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Annuler',
                  style: TextStyle(color: _C.ivoire.withOpacity(0.54))),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(ctx);
                final data = {
                  'cursus_id': _cursus['id'],
                  'module_id': moduleId,
                  'titre': titreCtrl.text.trim(),
                  'type': type,
                  'description': descCtrl.text.trim(),
                  'duree_minutes': int.tryParse(dureeCtrl.text) ?? 30,
                  'seuil_reussite': int.tryParse(seuilCtrl.text) ?? 70,
                  'ordre': 99,
                  'actif': true,
                };
                await _save('cursus_evaluations', e?['id'], data, isNew,
                    'Évaluation');
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: _C.or,
                foregroundColor: Colors.black,
              ),
              child: const Text('Enregistrer',
                  style: TextStyle(fontWeight: FontWeight.w900)),
            ),
          ],
        ),
      ),
    );
  }

  void _deleteEvaluation(Map<String, dynamic> e) {
    _confirmDelete('cursus_evaluations', e['id'], 'évaluation');
  }

  // ===========================================================================
  // FORMULAIRE SESSION
  // ===========================================================================
  void _editSession(Map<String, dynamic>? s) {
    final isNew = s == null;
    String rythme = isNew ? 'soir' : '${s['rythme'] ?? 'soir'}';
    String statut = isNew ? 'planifie' : '${s['statut'] ?? 'planifie'}';

    final nomCtrl =
        TextEditingController(text: isNew ? '' : '${s['nom_cohorte']}');
    final dateDebutCtrl = TextEditingController(
        text: isNew
            ? DateTime.now().toIso8601String()
            : '${s['date_debut'] ?? ''}');
    final dateFinCtrl =
        TextEditingController(text: isNew ? '' : '${s['date_fin'] ?? ''}');
    final placesCtrl = TextEditingController(
        text: isNew ? '30' : '${s['places_max'] ?? 30}');
    final placesRestCtrl = TextEditingController(
        text: isNew ? '30' : '${s['places_restantes'] ?? 30}');
    final formateurCtrl = TextEditingController(
        text: isNew ? '' : '${s['formateur_principal'] ?? ''}');

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          backgroundColor: _C.nuit2,
          titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
          contentPadding: const EdgeInsets.all(20),
          title: Text(isNew ? 'Nouvelle session' : 'Éditer la session',
              style: _serif(16, color: _C.ivoire)),
          content: SizedBox(
            width: 550,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _formField('Nom de la cohorte', nomCtrl),
                  _formField('Date début (ISO)', dateDebutCtrl),
                  _formField('Date fin (ISO)', dateFinCtrl),
                  _dropdownFormField(
                    'Rythme',
                    rythme,
                    const [
                      DropdownMenuItem(value: 'soir', child: Text('🌙 Soir')),
                      DropdownMenuItem(
                          value: 'weekend', child: Text('📅 Week-end')),
                      DropdownMenuItem(
                          value: 'intensif', child: Text('⚡ Intensif')),
                      DropdownMenuItem(
                          value: 'libre', child: Text('🕐 Libre')),
                    ],
                    (v) => setS(() => rythme = v ?? 'soir'),
                  ),
                  _formField('Places max', placesCtrl,
                      keyboardType: TextInputType.number),
                  _formField('Places restantes', placesRestCtrl,
                      keyboardType: TextInputType.number),
                  _formField('Formateur principal', formateurCtrl),
                  _dropdownFormField(
                    'Statut',
                    statut,
                    const [
                      DropdownMenuItem(
                          value: 'planifie', child: Text('Planifié')),
                      DropdownMenuItem(value: 'ouvert', child: Text('Ouvert')),
                      DropdownMenuItem(value: 'complet', child: Text('Complet')),
                      DropdownMenuItem(
                          value: 'en_cours', child: Text('En cours')),
                      DropdownMenuItem(
                          value: 'termine', child: Text('Terminé')),
                      DropdownMenuItem(value: 'annule', child: Text('Annulé')),
                    ],
                    (v) => setS(() => statut = v ?? 'planifie'),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Annuler',
                  style: TextStyle(color: _C.ivoire.withOpacity(0.54))),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(ctx);
                final data = {
                  'cursus_id': _cursus['id'],
                  'nom_cohorte': nomCtrl.text.trim(),
                  'date_debut': dateDebutCtrl.text.trim(),
                  'date_fin': dateFinCtrl.text.trim().isEmpty
                      ? null
                      : dateFinCtrl.text.trim(),
                  'rythme': rythme,
                  'places_max': int.tryParse(placesCtrl.text) ?? 30,
                  'places_restantes': int.tryParse(placesRestCtrl.text) ?? 30,
                  'formateur_principal': formateurCtrl.text.trim(),
                  'statut': statut,
                  'actif': true,
                };
                await _save('cursus_sessions', s?['id'], data, isNew,
                    'Session');
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: _C.or,
                foregroundColor: Colors.black,
              ),
              child: const Text('Enregistrer',
                  style: TextStyle(fontWeight: FontWeight.w900)),
            ),
          ],
        ),
      ),
    );
  }


  // ===========================================================================
  // SEANCES DE COHORTE (un module par seance, jour et heure libres)
  // ===========================================================================
  List<Map<String, dynamic>> _seancesDe(Map<String, dynamic> s) =>
      _seances.where((x) => x['session_id'] == s['id']).toList()
        ..sort((a, b) => (a['numero'] ?? 0).compareTo(b['numero'] ?? 0));

  Future<void> _genererSeances(Map<String, dynamic> s) async {
    try {
      final existantes = _seancesDe(s).map((x) => x['module_id']).toSet();
      final debut = DateTime.tryParse('${s['date_debut'] ?? ''}') ??
          DateTime.now();
      final aCreer = <Map<String, dynamic>>[];
      for (final m in _modules) {
        if (existantes.contains(m['id'])) continue;
        final num = (m['numero'] ?? 1) as int;
        final slug = '${s['nom_cohorte']}'
            .replaceAll(RegExp(r'[^A-Za-z0-9]+'), '-')
            .replaceAll(RegExp(r'^-+|-+$'), '');
        aCreer.add({
          'session_id': s['id'],
          'module_id': m['id'],
          'numero': num,
          'lien_jitsi': () {
            const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
            final r = Random.secure();
            final code =
                List.generate(6, (_) => chars[r.nextInt(chars.length)]).join();
            final room = 'IANEL-$slug-Module$num-$code';
            final titre = '${s['nom_cohorte']} — Module $num';
            return 'https://neurocitoyenapp.africa-neuro-educ.org/salle?salle=${Uri.encodeComponent(room)}&titre=${Uri.encodeComponent(titre)}';
          }(),
          'date_seance':
              debut.add(Duration(days: 7 * (num - 1))).toUtc().toIso8601String(),
          'statut': 'planifie',
        });
      }
      if (aCreer.isEmpty) {
        _toast('Toutes les séances existent déjà');
        return;
      }
      await _db.from('cursus_session_seances').insert(aCreer);
      await _load();
      _toast('${aCreer.length} séance(s) créée(s) ✅');
    } catch (e) {
      _toast('Erreur : $e', rouge: true);
    }
  }

  String _fmtDate(dynamic v) {
    final d = DateTime.tryParse('${v ?? ''}');
    if (d == null) return 'date à fixer';
    final l = d.toLocal();
    String deux(int n) => n.toString().padLeft(2, '0');
    return '${deux(l.day)}/${deux(l.month)}/${l.year} à ${deux(l.hour)}:${deux(l.minute)}';
  }


  String _dateFr(dynamic v) {
    final d = DateTime.tryParse('${v ?? ''}')?.toUtc();
    if (d == null) return 'date à fixer';
    const jours = ['lundi','mardi','mercredi','jeudi','vendredi','samedi','dimanche'];
    const mois = ['janvier','février','mars','avril','mai','juin','juillet','août','septembre','octobre','novembre','décembre'];
    String deux(int n) => n.toString().padLeft(2, '0');
    return '${jours[d.weekday - 1]} ${d.day} ${mois[d.month - 1]} ${d.year} à ${deux(d.hour)}h${deux(d.minute)} GMT (${deux((d.hour + 1) % 24)}h${deux(d.minute)} à Cotonou)';
  }

  Future<void> _publierAnnonce(Map<String, dynamic> a) async {
    var q = _db.from('annonces_cohorte').update({'actif': false})
        .eq('type', a['type']).eq('session_id', a['session_id']);
    if (a['seance_id'] != null) q = q.eq('seance_id', a['seance_id']);
    await q;
    await _db.from('annonces_cohorte').insert(a);
  }


  Future<void> _choisirMembres(TextEditingController emailsCtrl) async {
    List<Map<String, dynamic>> membres = [];
    try {
      final res = await _db.from('users')
          .select('id, nom, prenoms, email').order('nom');
      membres = List<Map<String, dynamic>>.from(res)
          .where((u) => '${u['email'] ?? ''}'.contains('@')).toList();
    } catch (e) {
      _toast('Erreur membres : $e', rouge: true);
      return;
    }
    if (!mounted) return;
    final coches = <String>{};
    String recherche = '';
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          final visibles = membres.where((u) {
            final t = '${u['prenoms'] ?? ''} ${u['nom'] ?? ''} ${u['email']}'.toLowerCase();
            return t.contains(recherche.toLowerCase());
          }).toList();
          return AlertDialog(
            backgroundColor: _C.nuit2,
            title: Text('Choisir parmi les membres (${membres.length})',
                style: _serif(16, color: _C.ivoire)),
            content: SizedBox(
              width: 520,
              height: 460,
              child: Column(children: [
                TextField(
                  style: TextStyle(color: _C.ivoire),
                  decoration: InputDecoration(
                      hintText: 'Rechercher un nom ou un email...',
                      hintStyle: TextStyle(color: _C.ivoire.withOpacity(0.38))),
                  onChanged: (v) => setS(() => recherche = v),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: ListView(
                    children: visibles.map((u) {
                      final email = '${u['email']}';
                      return CheckboxListTile(
                        dense: true,
                        activeColor: _C.vert,
                        value: coches.contains(email),
                        title: Text(
                            '${u['prenoms'] ?? ''} ${(u['nom'] ?? '').toString().toUpperCase()}'.trim(),
                            style: TextStyle(color: _C.ivoire, fontSize: 13)),
                        subtitle: Text(email,
                            style: TextStyle(color: _C.ivoire.withOpacity(0.54), fontSize: 11)),
                        onChanged: (v) => setS(() {
                          if (v == true) { coches.add(email); } else { coches.remove(email); }
                        }),
                      );
                    }).toList(),
                  ),
                ),
              ]),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text('Annuler', style: TextStyle(color: _C.ivoire.withOpacity(0.54))),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                    backgroundColor: _C.vert, foregroundColor: _C.ivoire),
                onPressed: () {
                  final existants = emailsCtrl.text
                      .split(RegExp(r'[\s,;]+'))
                      .where((e) => e.contains('@')).toSet();
                  existants.addAll(coches);
                  emailsCtrl.text = existants.join(', ');
                  Navigator.pop(ctx);
                },
                child: Text('Ajouter (${coches.length})'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _dialogueEnvoi(String titre, String texte, Map<String, dynamic> annonce) {
    final emailsCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _C.nuit2,
        title: Text(titre, style: _serif(16, color: _C.ivoire)),
        content: SizedBox(
          width: 550,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SelectableText(texte,
                    style: TextStyle(color: _C.ivoire, fontSize: 13, height: 1.5)),
                const SizedBox(height: 16),
                Text('DESTINATAIRES EMAIL',
                    style: TextStyle(color: _C.or, fontSize: 10,
                        letterSpacing: 2, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                TextField(
                  controller: emailsCtrl,
                  maxLines: 3,
                  style: TextStyle(color: _C.ivoire, fontSize: 12),
                  decoration: InputDecoration(
                    hintText: 'Emails à la main, séparés par des virgules, inscrits ou non...',
                    hintStyle: TextStyle(color: _C.ivoire.withOpacity(0.38), fontSize: 12),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                _actionBtn(Icons.people, 'Choisir parmi les membres', _C.violet,
                    () => _choisirMembres(emailsCtrl)),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Fermer', style: TextStyle(color: _C.ivoire.withOpacity(0.54))),
          ),
          TextButton.icon(
            icon: Icon(Icons.copy, size: 16, color: _C.or),
            label: Text('Copier (WhatsApp / email)',
                style: TextStyle(color: _C.or)),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: texte));
              _toast('Texte copié ✅ Collez-le dans WhatsApp ou votre email');
            },
          ),
          TextButton.icon(
            icon: Icon(Icons.send, size: 16, color: _C.orClair),
            label: Text('Envoyer par email',
                style: TextStyle(color: _C.orClair)),
            onPressed: () async {
              final emails = emailsCtrl.text
                  .split(RegExp(r'[\s,;]+'))
                  .where((e) => e.contains('@')).toList();
              if (emails.isEmpty) {
                _toast('Ajoutez au moins un email, à la main ou parmi les membres',
                    rouge: true);
                return;
              }
              _toast('Envoi depuis info@africa-neuro-educ.org...');
              try {
                final res = await _db.functions.invoke('send-invitation',
                    body: {
                      'destinataires': emails,
                      'sujet': titre,
                      'texte': texte,
                    });
                final data = res.data;
                if (data is Map && data['ok'] == true) {
                  if (ctx.mounted) Navigator.pop(ctx);
                  _toast('Email envoyé depuis info@africa-neuro-educ.org à ${data['envoyes']} destinataire(s) en copie cachée ✅');
                } else {
                  _toast('Erreur envoi : ${data is Map ? data['error'] : data}',
                      rouge: true);
                }
              } catch (e) {
                _toast('Erreur envoi : $e', rouge: true);
              }
            },
          ),
          ElevatedButton.icon(
            icon: const Icon(Icons.campaign, size: 16),
            label: const Text('Publier dans l\'app'),
            style: ElevatedButton.styleFrom(
                backgroundColor: _C.vert, foregroundColor: _C.ivoire),
            onPressed: () async {
              try {
                await _publierAnnonce(annonce);
                if (ctx.mounted) Navigator.pop(ctx);
                _toast('Annonce publiée dans le tableau de bord des membres ✅');
              } catch (e) {
                _toast('Erreur : $e', rouge: true);
              }
            },
          ),
        ],
      ),
    );
  }

  void _inviter(Map<String, dynamic> s) {
    final seances = _seancesDe(s);
    if (seances.isEmpty) {
      _toast('Générez d\'abord les séances de cette cohorte', rouge: true);
      return;
    }
    final cursus = '${_cursus['nom'] ?? _cursus['titre'] ?? 'Le Mur Invisible'}';
    final lignes = seances.map((x) {
      final mod = _modules.firstWhere((m) => m['id'] == x['module_id'],
          orElse: () => <String, dynamic>{});
      return '• Module ${x['numero']} — ${mod['titre'] ?? ''} : ${_dateFr(x['date_seance'])}';
    }).join('\n');
    final lien = 'https://neurocitoyenapp.africa-neuro-educ.org/universite';
    final texte = 'Invitation — $cursus\n\n'
        'Vous êtes invité(e) à rejoindre la ${s['nom_cohorte']} du cursus $cursus, en ligne, un module par semaine :\n\n'
        '$lignes\n\n'
        'Chaque séance se tient dans notre salle virtuelle IANEL. Le lien de votre salle vous sera rappelé avant chaque module.\n\n'
        'Pour participer, deux étapes :\n\n'
        '1) Si vous n\'avez pas encore de compte : ouvrez https://neurocitoyenapp.africa-neuro-educ.org/carte et choisissez votre pays, soit directement sur la CARTE DE L\'AFRIQUE, soit dans la liste des pays sous la carte, puis inscrivez-vous. IMPORTANT : choisissez bien votre pays, même si vous faites partie de la diaspora et vivez hors d\'Afrique, c\'est votre pays d\'appartenance qui compte.\n\n'
        '2) Une fois votre compte créé (ou si vous en avez déjà un, connectez-vous) : $lien , ouvrez le cursus $cursus et cliquez sur « S\'inscrire » à la ${s['nom_cohorte']}.\n\n'
        'Places limitées à ${s['places_max'] ?? 40}.\n\n'
        'Ligue Panafricaine de la Neurocitoyenneté — IANEL\ninfo@africa-neuro-educ.org\nhttps://neurocitoyenapp.africa-neuro-educ.org';
    _dialogueEnvoi('Inviter · ${s['nom_cohorte']}', texte, {
      'type': 'invitation',
      'session_id': s['id'],
      'titre': 'Invitation : ${s['nom_cohorte']} — $cursus',
      'message': texte,
      'lien': '/universite',
      'cible': 'tous',
    });
  }

  void _rappeler(Map<String, dynamic> s, Map<String, dynamic> x) {
    final mod = _modules.firstWhere((m) => m['id'] == x['module_id'],
        orElse: () => <String, dynamic>{});
    final lien = '${x['lien_jitsi'] ?? ''}';
    final texte = 'Rappel — ${s['nom_cohorte']}\n\n'
        'Votre séance du Module ${x['numero']} — ${mod['titre'] ?? ''} a lieu ${_dateFr(x['date_seance'])}.\n\n'
        'Entrez dans la salle virtuelle IANEL ici :\n$lien\n\n'
        'Connectez-vous quelques minutes avant l\'heure, avec votre nom complet.\n\n'
        'Ligue Panafricaine de la Neurocitoyenneté — IANEL\ninfo@africa-neuro-educ.org\nhttps://neurocitoyenapp.africa-neuro-educ.org';
    _dialogueEnvoi('Rappeler · Module ${x['numero']}', texte, {
      'type': 'rappel',
      'session_id': s['id'],
      'seance_id': x['id'],
      'titre': 'Rappel : Module ${x['numero']} — ${mod['titre'] ?? ''}',
      'message': texte,
      'lien': lien,
      'cible': 'inscrits',
    });
  }

  void _voirSeances(Map<String, dynamic> s) {
    final seances = _seancesDe(s);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _C.nuit2,
        title: Text('Séances · ${s['nom_cohorte']}',
            style: _serif(16, color: _C.ivoire)),
        content: SizedBox(
          width: 550,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (seances.length < _modules.length) ...[
                  _actionBtn(Icons.auto_awesome,
                      'Générer les séances des ${_modules.length} modules',
                      _C.vert, () async {
                    Navigator.pop(ctx);
                    await _genererSeances(s);
                  }),
                  const SizedBox(height: 12),
                ],
                if (seances.isEmpty)
                  Text('Aucune séance pour cette cohorte.',
                      style: TextStyle(color: _C.ivoire.withOpacity(0.54), fontSize: 13))
                else
                  ...seances.map((x) {
                    final mod = _modules.firstWhere(
                        (m) => m['id'] == x['module_id'],
                        orElse: () => <String, dynamic>{});
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _C.nuit3,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: _C.teal.withOpacity(0.4)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                    'Module ${x['numero']} · ${mod['titre'] ?? ''}',
                                    style: TextStyle(
                                        color: _C.ivoire,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700)),
                                const SizedBox(height: 4),
                                Text(
                                    '${_fmtDate(x['date_seance'])} · ${x['statut']}',
                                    style: TextStyle(
                                        color: _C.ivoire.withOpacity(0.54), fontSize: 11)),
                                Text(
                                    (x['lien_jitsi'] ?? '').toString().isEmpty
                                        ? 'Lien Jitsi non renseigné'
                                        : '${x['lien_jitsi']}',
                                    style: TextStyle(
                                        color: _C.or, fontSize: 11)),
                              ],
                            ),
                          ),
                          Column(children: [
                            _actionBtn(Icons.notifications_active,
                                'Rappeler', _C.vert, () {
                              Navigator.pop(ctx);
                              _rappeler(s, x);
                            }),
                            const SizedBox(height: 6),
                            _actionBtn(Icons.edit, 'Éditer', _C.or, () {
                              Navigator.pop(ctx);
                              _editSeance(s, x);
                            }),
                          ]),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Fermer',
                style: TextStyle(color: _C.ivoire.withOpacity(0.54))),
          ),
        ],
      ),
    );
  }

  void _editSeance(Map<String, dynamic> s, Map<String, dynamic> x) {
    final d = DateTime.tryParse('${x['date_seance'] ?? ''}')?.toUtc();
    String deux(int n) => n.toString().padLeft(2, '0');
    final dateCtrl = TextEditingController(
        text: d == null
            ? ''
            : '${d.year}-${deux(d.month)}-${deux(d.day)} ${deux(d.hour)}:${deux(d.minute)}');
    final jitsiCtrl =
        TextEditingController(text: '${x['lien_jitsi'] ?? ''}');
    String statut = '${x['statut'] ?? 'planifie'}';
    final mod = _modules.firstWhere((m) => m['id'] == x['module_id'],
        orElse: () => <String, dynamic>{});
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          backgroundColor: _C.nuit2,
          title: Text('Module ${x['numero']} · ${mod['titre'] ?? ''}',
              style: _serif(16, color: _C.ivoire)),
          content: SizedBox(
            width: 500,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _formField('Date et heure GMT (AAAA-MM-JJ HH:MM)', dateCtrl),
                  _formField('Lien Jitsi', jitsiCtrl),
                  _dropdownFormField(
                    'Statut',
                    statut,
                    const [
                      DropdownMenuItem(
                          value: 'planifie', child: Text('Planifiée')),
                      DropdownMenuItem(value: 'ouvert', child: Text('Ouverte')),
                      DropdownMenuItem(
                          value: 'termine', child: Text('Terminée')),
                      DropdownMenuItem(
                          value: 'annule', child: Text('Annulée')),
                    ],
                    (v) => setS(() => statut = v ?? 'planifie'),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Annuler',
                  style: TextStyle(color: _C.ivoire.withOpacity(0.54))),
            ),
            ElevatedButton(
              onPressed: () async {
                final parsed =
                    DateTime.tryParse('${dateCtrl.text.trim().replaceAll(' ', 'T')}:00Z');
                if (parsed == null) {
                  _toast('Date invalide, format AAAA-MM-JJ HH:MM',
                      rouge: true);
                  return;
                }
                Navigator.pop(ctx);
                await _save(
                    'cursus_session_seances',
                    x['id'],
                    {
                      'date_seance': parsed.toUtc().toIso8601String(),
                      'lien_jitsi': jitsiCtrl.text.trim().isEmpty
                          ? null
                          : jitsiCtrl.text.trim(),
                      'statut': statut,
                    },
                    false,
                    'Séance');
                // Propager aux seances suivantes : +7 jours chacune, meme heure
                try {
                  final num = (x['numero'] ?? 1) as int;
                  for (final autre in _seancesDe(s)) {
                    final n2 = (autre['numero'] ?? 0) as int;
                    if (n2 > num) {
                      await _db
                          .from('cursus_session_seances')
                          .update({
                            'date_seance': parsed
                                .add(Duration(days: 7 * (n2 - num)))
                                .toUtc()
                                .toIso8601String()
                          })
                          .eq('id', autre['id']);
                    }
                  }
                  await _load();
                } catch (_) {}
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: _C.or,
                foregroundColor: Colors.black,
              ),
              child: const Text('Enregistrer',
                  style: TextStyle(fontWeight: FontWeight.w900)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _voirInscrits(Map<String, dynamic> s) async {
    final inscrits =
        _inscriptions.where((i) => i['session_id'] == s['id']).toList();
    final noms = <String, String>{};
    if (inscrits.isNotEmpty) {
      try {
        final users = await _db
            .from('users')
            .select('id, nom, prenoms')
            .inFilter('id', inscrits.map((i) => i['user_id']).toList());
        for (final u in users) {
          noms['${u['id']}'] =
              '${u['prenoms'] ?? ''} ${(u['nom'] ?? '').toString().toUpperCase()}'
                  .trim();
        }
      } catch (_) {}
    }
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _C.nuit2,
        title: Text('Inscrits · ${s['nom_cohorte']} (${inscrits.length})',
            style: _serif(16, color: _C.ivoire)),
        content: SizedBox(
          width: 500,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (inscrits.isEmpty)
                  Text('Aucun inscrit pour le moment.',
                      style: TextStyle(color: _C.ivoire.withOpacity(0.54), fontSize: 13))
                else
                  ...inscrits.map((i) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            Icon(Icons.person,
                                color: _C.or, size: 16),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                  noms['${i['user_id']}']?.isNotEmpty == true
                                      ? noms['${i['user_id']}']!
                                      : '${i['user_id']}',
                                  style: TextStyle(
                                      color: _C.ivoire, fontSize: 13)),
                            ),
                            Text(_fmtDate(i['created_at']),
                                style: TextStyle(
                                    color: _C.ivoire.withOpacity(0.54), fontSize: 11)),
                          ],
                        ),
                      )),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Fermer',
                style: TextStyle(color: _C.ivoire.withOpacity(0.54))),
          ),
        ],
      ),
    );
  }

  void _deleteSession(Map<String, dynamic> s) {
    _confirmDelete('cursus_sessions', s['id'], 'session');
  }

  // ===========================================================================
  // FORMULAIRE CONDITION
  // ===========================================================================
  void _editCondition(Map<String, dynamic>? c) {
    final isNew = c == null;
    String type = isNew ? 'prerequis' : '${c['type'] ?? 'prerequis'}';
    bool obligatoire = isNew ? true : (c['obligatoire'] == true);

    final titreCtrl = TextEditingController(text: isNew ? '' : '${c['titre']}');
    final descCtrl =
        TextEditingController(text: isNew ? '' : '${c['description'] ?? ''}');
    final valeurCtrl =
        TextEditingController(text: isNew ? '' : '${c['valeur'] ?? ''}');

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          backgroundColor: _C.nuit2,
          titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
          contentPadding: const EdgeInsets.all(20),
          title: Text(isNew ? 'Nouvelle condition' : 'Éditer la condition',
              style: _serif(16, color: _C.ivoire)),
          content: SizedBox(
            width: 500,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _dropdownFormField(
                    'Type',
                    type,
                    const [
                      DropdownMenuItem(
                          value: 'prerequis', child: Text('Prérequis')),
                      DropdownMenuItem(
                          value: 'document', child: Text('Document')),
                      DropdownMenuItem(value: 'age', child: Text('Âge')),
                      DropdownMenuItem(
                          value: 'experience', child: Text('Expérience')),
                    ],
                    (v) => setS(() => type = v ?? 'prerequis'),
                  ),
                  _formField('Titre', titreCtrl),
                  _formField('Description', descCtrl, maxLines: 2),
                  _formField('Valeur (ex: 21, etape_1)', valeurCtrl),
                  Row(
                    children: [
                      Text('Obligatoire',
                          style: TextStyle(
                              color: _C.ivoire.withOpacity(0.70), fontSize: 13)),
                      const Spacer(),
                      Switch(
                        value: obligatoire,
                        activeColor: _C.or,
                        onChanged: (v) => setS(() => obligatoire = v),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Annuler',
                  style: TextStyle(color: _C.ivoire.withOpacity(0.54))),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(ctx);
                final data = {
                  'cursus_id': _cursus['id'],
                  'type': type,
                  'titre': titreCtrl.text.trim(),
                  'description': descCtrl.text.trim(),
                  'valeur': valeurCtrl.text.trim(),
                  'obligatoire': obligatoire,
                  'ordre': 99,
                  'actif': true,
                };
                await _save('cursus_conditions', c?['id'], data, isNew,
                    'Condition');
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: _C.or,
                foregroundColor: Colors.black,
              ),
              child: const Text('Enregistrer',
                  style: TextStyle(fontWeight: FontWeight.w900)),
            ),
          ],
        ),
      ),
    );
  }

  void _deleteCondition(Map<String, dynamic> c) {
    _confirmDelete('cursus_conditions', c['id'], 'condition');
  }
}
