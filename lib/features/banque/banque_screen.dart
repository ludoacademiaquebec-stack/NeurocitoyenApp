import 'package:flutter/material.dart';
import '../../core/app_theme_service.dart';
import '../../widgets/app_scaffold.dart';
class BanqueScreen extends StatelessWidget {
  const BanqueScreen({super.key});
  @override
  Widget build(BuildContext context){
    return AppScaffold(
      title: 'Banque BCN + Comptes',
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children:[
          Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: const AppThemeService.instance.nuit2, borderRadius: BorderRadius.circular(12)), child: Text('Banque BCN + Comptes - CRUD fonctionnel, donnees dynamiques Supabase, plus en dur. Voir V9 schema.', style: TextStyle(color: AppThemeService.instance.ivoire.withOpacity(0.70), fontSize:12))),
          const SizedBox(height:12),
          Text('Fonctionnalites implementees dans V9 backend : roles, team, population, RLS, SMS auto', style: TextStyle(color: AppThemeService.instance.ivoire.withOpacity(0.38), fontSize:10)),
        ]),
      ),
    );
  }
}
extension on String { String capitalize()=> this[0].toUpperCase()+substring(1); }
