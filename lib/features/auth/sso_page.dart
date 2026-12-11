import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class SsoPage extends StatefulWidget {
  final String token;
  const SsoPage({super.key, required this.token});
  @override
  State<SsoPage> createState() => _SsoPageState();
}

class _SsoPageState extends State<SsoPage> {
  @override
  void initState() {
    super.initState();
    _verifier();
  }

  Future<void> _verifier() async {
    if (widget.token.isEmpty) {
      if (mounted) context.go('/inscription');
      return;
    }
    try {
      final res = await http.post(
        Uri.parse('https://2asinternational.org/BIIC/public/api_sso_verify.php'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'token': widget.token}),
      );
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (data['ok'] == true && data['profil'] is Map) {
        final profil = data['profil'] as Map<String, dynamic>;
        final p = await SharedPreferences.getInstance();
        await p.setString('code_parrain', (profil['code_cooptation'] ?? '').toString());
        await p.setString('biic_email', (profil['email'] ?? '').toString());
        await p.setString('biic_osc_nom', (profil['osc_nom'] ?? '').toString());
        await p.setString('biic_pays', (profil['pays'] ?? '').toString());
        await p.setString('biic_ville', (profil['ville'] ?? '').toString());
        await p.setString('biic_role_code', (profil['role_code'] ?? '').toString());
        await p.setString('biic_user_id', (profil['user_id'] ?? '').toString());
        await p.setString('biic_parrain_nom', (profil['parrain_nom'] ?? '').toString());
        await p.setString('biic_parrain_code', (profil['parrain_code'] ?? '').toString());
        await p.setString('biic_parrain_pays', (profil['parrain_pays'] ?? '').toString());
        await p.setString('biic_parrain_role_code', (profil['parrain_role_code'] ?? '').toString());
        if (mounted) context.go('/universite');
        return;
      }
    } catch (_) {}
    if (mounted) context.go('/inscription');
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}
