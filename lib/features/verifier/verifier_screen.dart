import 'package:flutter/material.dart';
import '../../core/app_theme_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class VerifierScreen extends StatefulWidget {
  final String code;
  const VerifierScreen({super.key, required this.code});
  @override
  State<VerifierScreen> createState() => _VerifierScreenState();
}

class _VerifierScreenState extends State<VerifierScreen> {
  String _etat = 'Vérification...';
  String _detail = '';
  @override
  void initState() { super.initState(); _check(); }
  Future<void> _check() async {
    try {
      final p = await Supabase.instance.client.from('users').select('id, nom, prenoms, mon_code_cooptation').eq('mon_code_cooptation', widget.code).maybeSingle();
      if (p != null) {
        final cert = await Supabase.instance.client.from('certificats').select('numero_certificat, date_emission, valide').eq('user_id', p['id'] ?? '').maybeSingle();
        setState(() { _etat = '✅ Certificat Authentique'; _detail = '${p['prenoms'] ?? ''} ${p['nom'] ?? ''}\nCode : ${widget.code}\n${cert != null ? 'N° ${cert['numero_certificat']} - ${cert['date_emission']}' : 'Certificat en cours de vérification'}'; });
      } else {
        // Essai par numero_certificat
        final c = await Supabase.instance.client.from('certificats').select('numero_certificat, date_emission').eq('numero_certificat', widget.code).maybeSingle();
        if (c != null) { setState(() { _etat = '✅ Certificat Authentique'; _detail = 'N° ${c['numero_certificat']}\nDélivré le ${c['date_emission']}'; }); }
        else { setState(() { _etat = '❌ Code introuvable'; _detail = 'Ce code ne correspond à aucun certificat de la Ligue.'; }); }
      }
    } catch (e) { setState(() { _etat = 'Erreur de vérification'; _detail = '$e'; }); }
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(backgroundColor: const AppThemeService.instance.nuit, appBar: AppBar(title: const Text('Vérifier un certificat'), backgroundColor: const AppThemeService.instance.nuit), body: Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [const Text('LIGUE PANAFRICAINE DE LA NEUROCITOYENNETÉ', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFE0A82E), fontWeight: FontWeight.bold)), const SizedBox(height: 20), Text(_etat, textAlign: TextAlign.center, style: TextStyle(color: AppThemeService.instance.ivoire, fontSize: 22, fontWeight: FontWeight.bold)), const SizedBox(height: 12), Text(_detail, textAlign: TextAlign.center, style: TextStyle(color: AppThemeService.instance.ivoire.withOpacity(0.70)))]))));
  }
}
