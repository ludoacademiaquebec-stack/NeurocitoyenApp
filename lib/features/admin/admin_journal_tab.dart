import 'package:flutter/material.dart';
import '../../core/app_theme_service.dart';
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

class AdminJournalTab extends StatefulWidget {
  const AdminJournalTab({super.key});
  @override
  State<AdminJournalTab> createState() => _AdminJournalTabState();
}

class _AdminJournalTabState extends State<AdminJournalTab>
    with TickerProviderStateMixin {
  late final TabController _subTabCtrl;
  bool _loading = true;

  List<Map<String, dynamic>> _edits = [];
  List<Map<String, dynamic>> _sessions = [];

  String _search = '';
  String? _filtreTable;

  SupabaseClient get _db => Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    _subTabCtrl = TabController(length: 2, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _subTabCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final edits = await _db
          .from('edit_log')
          .select()
          .order('created_at', ascending: false)
          .limit(200);
      final sessions = await _db
          .from('admin_sessions')
          .select()
          .order('login_at', ascending: false)
          .limit(100);

      setState(() {
        _edits = List<Map<String, dynamic>>.from(edits);
        _sessions = List<Map<String, dynamic>>.from(sessions);
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
      _toast('Erreur : $e', rouge: true);
    }
  }

  List<Map<String, dynamic>> get _editsFiltres {
    var list = _edits;

    if (_filtreTable != null) {
      list = list.where((e) => e['table_name'] == _filtreTable).toList();
    }

    if (_search.isNotEmpty) {
      final s = _search.toLowerCase();
      list = list.where((e) {
        final table = (e['table_name'] ?? '').toString().toLowerCase();
        final email = (e['user_email'] ?? '').toString().toLowerCase();
        final action = (e['action'] ?? '').toString().toLowerCase();
        return table.contains(s) || email.contains(s) || action.contains(s);
      }).toList();
    }

    return list;
  }

  List<String> get _tablesDispo {
    final tables = <String>{};
    for (final e in _edits) {
      final t = e['table_name']?.toString();
      if (t != null && t.isNotEmpty) tables.add(t);
    }
    return tables.toList()..sort();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Center(child: CircularProgressIndicator(color: _C.or));
    }

    return Column(
      children: [
        _header(),
        Container(
          color: _C.nuit3,
          child: TabBar(
            controller: _subTabCtrl,
            indicatorColor: _C.or,
            labelColor: _C.or,
            unselectedLabelColor: _C.ivoire.withOpacity(0.54),
            labelStyle: const TextStyle(
                fontSize: 11, fontWeight: FontWeight.bold),
            tabs: [
              Tab(
                  text: 'Éditions (${_edits.length})',
                  icon: const Icon(Icons.edit, size: 16)),
              Tab(
                  text: 'Connexions (${_sessions.length})',
                  icon: const Icon(Icons.login, size: 16)),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _subTabCtrl,
            children: [
              _journalEdits(),
              _journalSessions(),
            ],
          ),
        ),
      ],
    );
  }

  // ===========================================================================
  // HEADER
  // ===========================================================================
  Widget _header() {
    return Container(
      padding: const EdgeInsets.all(16),
      color: _C.nuit2,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _C.or.withOpacity(0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.history, color: _C.or, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Journal d\'édition', style: _serif(18)),
                Text(
                  '${_edits.length} éditions · ${_sessions.length} connexions',
                  style: TextStyle(
                      color: _C.ivoire.withOpacity(0.54), fontSize: 11),
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.refresh, color: _C.or),
            onPressed: _load,
            tooltip: 'Rafraîchir',
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // SOUS-TAB 1 : ÉDITIONS
  // ===========================================================================
  Widget _journalEdits() {
    return Column(
      children: [
        _filtresEdits(),
        Expanded(child: _listeEdits()),
      ],
    );
  }

  Widget _filtresEdits() {
    return Container(
      padding: const EdgeInsets.all(12),
      color: _C.nuit3,
      child: Column(
        children: [
          TextField(
            style: TextStyle(color: _C.ivoire, fontSize: 13),
            decoration: InputDecoration(
              hintText: 'Rechercher par table, email, action...',
              hintStyle: TextStyle(
                  color: _C.ivoire.withOpacity(0.38), fontSize: 12),
              prefixIcon: Icon(Icons.search,
                  color: _C.ivoire.withOpacity(0.38), size: 18),
              filled: true,
              fillColor: _C.ivoire.withOpacity(0.05),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none,
              ),
              isDense: true,
            ),
            onChanged: (v) => setState(() => _search = v),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 32,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _chipTable(null, 'Toutes'),
                for (final t in _tablesDispo) _chipTable(t, t),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _chipTable(String? table, String label) {
    final sel = _filtreTable == table;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(
        label: Text(
          label,
          style: TextStyle(
            color: sel ? Colors.black : _C.ivoire.withOpacity(0.70),
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
        selected: sel,
        onSelected: (_) =>
            setState(() => _filtreTable = sel ? null : table),
        selectedColor: _C.or,
        backgroundColor: _C.ivoire.withOpacity(0.10),
        side: BorderSide(color: _C.or.withOpacity(0.3)),
        showCheckmark: false,
      ),
    );
  }

  Widget _listeEdits() {
    final list = _editsFiltres;

    if (list.isEmpty) {
      return Center(
        child: Text(
          'Aucune édition enregistrée',
          style: TextStyle(color: _C.ivoire.withOpacity(0.54), fontSize: 13),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: list.length,
      itemBuilder: (c, i) => _editTile(list[i]),
    );
  }

  Widget _editTile(Map<String, dynamic> e) {
    final table = e['table_name'] ?? '—';
    final action = e['action'] ?? '—';
    final email = e['user_email'] ?? '—';
    final dateStr = e['created_at']?.toString() ?? '';
    final date = dateStr.length >= 19 ? dateStr.substring(0, 19) : dateStr;

    final color = _actionColor(action);

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _C.nuit2,
        borderRadius: BorderRadius.circular(8),
        border: Border(
          left: BorderSide(color: color, width: 3),
        ),
      ),
      child: Row(
        children: [
          Icon(_actionIcon(action), color: color, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        action.toString().toUpperCase(),
                        style: TextStyle(
                          color: color,
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        table,
                        style: TextStyle(
                          color: _C.ivoire,
                          fontSize: 12,
                          fontFamily: 'monospace',
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  email,
                  style: TextStyle(
                    color: _C.ivoire.withOpacity(0.54),
                    fontSize: 10,
                  ),
                ),
                Text(
                  date,
                  style: TextStyle(
                    color: _C.ivoire.withOpacity(0.38),
                    fontSize: 9,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _actionColor(String action) {
    switch (action) {
      case 'insert':
        return _C.vert;
      case 'update':
        return _C.or;
      case 'delete':
        return _C.rouge;
      default:
        return _C.ivoire.withOpacity(0.54);
    }
  }

  IconData _actionIcon(String action) {
    switch (action) {
      case 'insert':
        return Icons.add_circle;
      case 'update':
        return Icons.edit;
      case 'delete':
        return Icons.delete;
      default:
        return Icons.info;
    }
  }

  // ===========================================================================
  // SOUS-TAB 2 : SESSIONS
  // ===========================================================================
  Widget _journalSessions() {
    if (_sessions.isEmpty) {
      return Center(
        child: Text(
          'Aucune session enregistrée',
          style: TextStyle(color: _C.ivoire.withOpacity(0.54), fontSize: 13),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _sessions.length,
      itemBuilder: (c, i) => _sessionTile(_sessions[i]),
    );
  }

  Widget _sessionTile(Map<String, dynamic> s) {
    final email = s['email'] ?? '—';
    final statut = s['statut'] ?? 'active';
    final loginStr = s['login_at']?.toString() ?? '';
    final logoutStr = s['logout_at']?.toString();
    final login = loginStr.length >= 19 ? loginStr.substring(0, 19) : loginStr;
    final logout = logoutStr != null && logoutStr.length >= 19
        ? logoutStr.substring(0, 19)
        : null;

    final color = statut == 'active' ? _C.vert : _C.ivoire.withOpacity(0.54);

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _C.nuit2,
        borderRadius: BorderRadius.circular(8),
        border: Border(
          left: BorderSide(color: color, width: 3),
        ),
      ),
      child: Row(
        children: [
          Icon(
            statut == 'active' ? Icons.login : Icons.logout,
            color: color,
            size: 18,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  email,
                  style: TextStyle(
                    color: _C.ivoire,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Connexion : $login',
                  style: TextStyle(
                    color: _C.ivoire.withOpacity(0.54),
                    fontSize: 10,
                  ),
                ),
                if (logout != null)
                  Text(
                    'Déconnexion : $logout',
                    style: TextStyle(
                      color: _C.ivoire.withOpacity(0.38),
                      fontSize: 10,
                    ),
                  ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              statut == 'active' ? 'ACTIVE' : 'FERMÉE',
              style: TextStyle(
                color: color,
                fontSize: 9,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // TOAST
  // ===========================================================================
  void _toast(String msg, {bool rouge = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      backgroundColor: rouge ? _C.rouge : _C.nuit2,
      content: Text(msg,
          style: TextStyle(
              color: rouge ? _C.ivoire : _C.or, fontSize: 12)),
      duration: const Duration(seconds: 2),
    ));
  }
}
