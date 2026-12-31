import 'package:flutter/material.dart';
import '../../core/app_theme_service.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _C {
  static Color get ivoire => AppThemeService.instance.ivoire;
  static Color get nuit => AppThemeService.instance.nuit;
  static Color get nuit2 => AppThemeService.instance.nuit2;
  static Color get nuit3 => AppThemeService.instance.nuit3;
  static Color get or => AppThemeService.instance.or;
  static Color get orClair => AppThemeService.instance.orClair;
  static Color get rouge => AppThemeService.instance.rouge;
}

class LoginUserScreen extends StatefulWidget {
  const LoginUserScreen({super.key});
  @override
  State<LoginUserScreen> createState() => _LoginUserScreenState();
}

class _LoginUserScreenState extends State<LoginUserScreen> {
  final _emailCtrl = TextEditingController();
  final _pwdCtrl = TextEditingController();
  bool _loading = false;
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _pwdCtrl.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    setState(() {
      _error = null;
      _loading = true;
    });

    final email = _emailCtrl.text.trim();
    final pwd = _pwdCtrl.text;

    if (email.isEmpty || pwd.isEmpty) {
      setState(() {
        _error = 'Email et mot de passe requis';
        _loading = false;
      });
      return;
    }

    try {
      final res = await Supabase.instance.client.auth.signInWithPassword(email: email, password: pwd);
      final uid = res.user?.id ?? '';
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('user_email', email);
      if (uid.isNotEmpty) await prefs.setString('user_id', uid);
      final u = await Supabase.instance.client.from('users').select('id, mon_code_cooptation, statut').eq('email', email).maybeSingle();
      if (u != null && u['statut'] == 'banni') {
        await Supabase.instance.client.auth.signOut();
        await prefs.remove('user_id');
        await prefs.remove('user_email');
        await prefs.remove('code_parrain');
        if (mounted == false) return;
        setState(() { _error = 'Compte suspendu. Contactez l\'administration.'; _loading = false; });
        return;
      }
      if (u != null) { await prefs.setString('user_id', u['id'].toString()); if (u['mon_code_cooptation'] != null) await prefs.setString('code_parrain', u['mon_code_cooptation'].toString()); }
    } catch (e) { if (mounted == false) return; setState(() { _error = 'Connexion echouee: ' + e.toString(); _loading = false; }); return; }
    if (mounted == false) return;
    context.go('/dashboard');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _C.nuit,
      appBar: AppBar(
        backgroundColor: _C.nuit,
        title: Text('Connexion',
            style: TextStyle(color: _C.ivoire, fontSize: 14)),
        iconTheme: IconThemeData(color: _C.or),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Column(
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: _C.or.withOpacity(0.15),
                    shape: BoxShape.circle,
                    border: Border.all(color: _C.or, width: 2),
                  ),
                  child: Icon(Icons.person, color: _C.or, size: 40),
                ),
                const SizedBox(height: 20),
                Text('Bienvenue Neurocitoyen',
                    style: TextStyle(
                        color: _C.ivoire,
                        fontSize: 22,
                        fontFamily: 'Georgia',
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Text('Connecte-toi pour accéder à ton espace',
                    style: TextStyle(color: _C.ivoire.withOpacity(0.54), fontSize: 12)),
                const SizedBox(height: 32),

                if (_error != null)
                  Container(
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: _C.rouge.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: _C.rouge.withOpacity(0.6)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.error_outline,
                            color: _C.rouge, size: 18),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(_error!,
                              style: TextStyle(
                                  color: _C.rouge, fontSize: 12)),
                        ),
                      ],
                    ),
                  ),

                TextField(
                  controller: _emailCtrl,
                  enabled: !_loading,
                  keyboardType: TextInputType.emailAddress,
                  style: TextStyle(color: _C.ivoire),
                  decoration: InputDecoration(
                    labelText: 'Email',
                    labelStyle: TextStyle(color: _C.ivoire.withOpacity(0.54)),
                    prefixIcon: Icon(Icons.email_outlined,
                        color: _C.or, size: 20),
                    filled: true,
                    fillColor: _C.nuit3,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: _C.ivoire.withOpacity(0.12)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: _C.ivoire.withOpacity(0.12)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: _C.or, width: 1.5),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                TextField(
                  controller: _pwdCtrl,
                  enabled: !_loading,
                  obscureText: _obscure,
                  onSubmitted: (_) => _login(),
                  style: TextStyle(color: _C.ivoire),
                  decoration: InputDecoration(
                    labelText: 'Mot de passe',
                    labelStyle: TextStyle(color: _C.ivoire.withOpacity(0.54)),
                    prefixIcon: Icon(Icons.lock_outline,
                        color: _C.or, size: 20),
                    suffixIcon: IconButton(
                      icon: Icon(
                          _obscure ? Icons.visibility_off : Icons.visibility,
                          color: _C.ivoire.withOpacity(0.54),
                          size: 20),
                      onPressed: () =>
                          setState(() => _obscure = !_obscure),
                    ),
                    filled: true,
                    fillColor: _C.nuit3,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: _C.ivoire.withOpacity(0.12)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: _C.ivoire.withOpacity(0.12)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: _C.or, width: 1.5),
                    ),
                  ),
                ),

                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _loading ? null : _login,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _C.or,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30)),
                    ),
                    child: _loading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.black),
                          )
                        : const Text('SE CONNECTER',
                            style: TextStyle(
                                fontWeight: FontWeight.w900, fontSize: 13)),
                  ),
                ),

                const SizedBox(height: 16),
                TextButton(
                  onPressed: () => context.go('/inscription?pays=BJ'),
                  child: Text(
                    'Pas encore membre ? S\'inscrire →',
                    style: TextStyle(color: _C.orClair, fontSize: 12),
                  ),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => context.go('/'),
                  child: Text(
                    '← Retour à l\'accueil',
                    style: TextStyle(color: _C.ivoire.withOpacity(0.54), fontSize: 12),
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
