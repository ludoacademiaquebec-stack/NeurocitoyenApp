import 'package:flutter/material.dart';
import '../../core/app_theme_service.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../widgets/app_scaffold.dart';

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});
  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _pwd = TextEditingController();
  final _pwd2 = TextEditingController();
  bool _loading = false;
  String? _error;
  String? _ok;

  @override
  void dispose() {
    _pwd.dispose();
    _pwd2.dispose();
    super.dispose();
  }

  Future<void> _valider() async {
    final p1 = _pwd.text;
    final p2 = _pwd2.text;
    if (p1.length < 8) {
      setState(() => _error = 'Mot de passe : 8 caractères minimum');
      return;
    }
    if (p1 != p2) {
      setState(() => _error = 'Les deux mots de passe ne correspondent pas');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await Supabase.instance.client.auth
          .updateUser(UserAttributes(password: p1));
      if (!mounted) return;
      setState(() {
        _loading = false;
        _ok = 'Mot de passe modifié. Redirection vers la connexion admin...';
      });
      await Future.delayed(const Duration(seconds: 2));
      if (mounted) context.go('/admin-login');
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error =
            'Lien expiré ou session absente. Redemande un lien de récupération, puis ouvre-le immédiatement. ($e)';
      });
    }
  }

  Widget _champ(TextEditingController c, String label) {
    return TextField(
      controller: c,
      obscureText: true,
      style: TextStyle(color: AppThemeService.instance.ivoire),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: AppThemeService.instance.ivoire.withOpacity(0.54)),
        filled: true,
        fillColor: const Color(0xFF071D20),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final email = Supabase.instance.client.auth.currentUser?.email;
    return AppScaffold(
      title: 'Nouveau mot de passe',
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(Icons.lock_reset,
                    color: Color(0xFFE0A82E), size: 56),
                const SizedBox(height: 16),
                Text('Choisir un nouveau mot de passe',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: AppThemeService.instance.ivoire,
                        fontSize: 20,
                        fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Text(email ?? 'Session de récupération en cours...',
                    textAlign: TextAlign.center,
                    style:
                        TextStyle(color: AppThemeService.instance.ivoire.withOpacity(0.54), fontSize: 12)),
                const SizedBox(height: 24),
                if (_error != null) ...[
                  Text(_error!,
                      style: const TextStyle(
                          color: Color(0xFFE08A7A), fontSize: 12)),
                  const SizedBox(height: 12),
                ],
                if (_ok != null) ...[
                  Text(_ok!,
                      style: const TextStyle(
                          color: Color(0xFF7AD6A8), fontSize: 12)),
                  const SizedBox(height: 12),
                ],
                _champ(_pwd, 'Nouveau mot de passe'),
                const SizedBox(height: 12),
                _champ(_pwd2, 'Confirmer le mot de passe'),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: _loading ? null : _valider,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFE0A82E),
                    foregroundColor: const Color(0xFF071D20),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(_loading ? '...' : 'VALIDER',
                      style: const TextStyle(fontWeight: FontWeight.w900)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
