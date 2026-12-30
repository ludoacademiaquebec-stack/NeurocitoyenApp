import 'package:flutter/material.dart';
import '../core/app_theme_service.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/l10n.dart';

class AppScaffold extends StatefulWidget {
  final Widget child;
  final String title;
  const AppScaffold({super.key, required this.child, required this.title});
  @override
  State<AppScaffold> createState() => _AppScaffoldState();
}

class _AppScaffoldState extends State<AppScaffold> {
  @override
  Widget build(BuildContext context){
    return Scaffold(
      backgroundColor: const AppThemeService.instance.nuit,
      appBar: AppBar(
        backgroundColor: const AppThemeService.instance.nuit,
        title: Text(widget.title, style: const TextStyle(fontSize:13)),
        actions: [
          IconButton(icon: const Icon(Icons.smart_toy, color: Color(0xFFE0A82E)), tooltip: 'IA Guide', onPressed: ()=>context.go('/ia-guide')),
          IconButton(icon: const Icon(Icons.person), onPressed: ()=>context.go('/profil')),
        ],
      ),
      drawer: Drawer(
        backgroundColor: const AppThemeService.instance.nuit2,
        child: ListView(children:[
          DrawerHeader(decoration: BoxDecoration(color: AppThemeService.instance.nuit), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children:[const Text('🧠', style: TextStyle(fontSize:30)), const SizedBox(height:8), Text(L10n.t('ligue'), style: TextStyle(color: AppThemeService.instance.ivoire, fontSize:11, fontWeight: FontWeight.bold)) ])),
          _item(context, Icons.home, 'Accueil', '/'),
          _item(context, Icons.map, L10n.t('carte'), '/carte'),
          _item(context, Icons.dashboard, L10n.t('dashboard'), '/dashboard'),
          _item(context, Icons.cast_for_education, L10n.t('universite'), '/universite'),
          _item(context, Icons.forum, L10n.t('forum'), '/forum'),
          _item(context, Icons.account_balance, L10n.t('banque'), '/banque'),
          _item(context, Icons.handshake, L10n.t('coop'), '/coop'),
          _item(context, Icons.person, L10n.t('profil'), '/profil'),
          _item(context, Icons.description, L10n.t('charte'), '/charte'),
          _item(context, Icons.attach_money, L10n.t('modele'), '/modele-eco'),
          _item(context, Icons.admin_panel_settings, L10n.t('admin'), '/admin'),
          Divider(color: AppThemeService.instance.ivoire.withOpacity(0.10)),
          ListTile(
            leading: const Icon(Icons.event, color: Color(0xFFE0A82E)),
            title: const Text('BIIC 2027',
                style: TextStyle(color: Color(0xFFE0A82E), fontSize: 12, fontWeight: FontWeight.bold)),
            subtitle: Text('Biennale Panafricaine',
                style: TextStyle(color: AppThemeService.instance.ivoire.withOpacity(0.54), fontSize: 10)),
            trailing: const Icon(Icons.open_in_new, color: Color(0xFFE0A82E), size: 14),
            onTap: () async {
              Navigator.of(context).pop();
              final url = (Uri.base.scheme == 'http' || Uri.base.scheme == 'https')
                  ? Uri.base.resolve('/biic/')
                  : Uri.parse('https://neurocitoyenapp.vercel.app/biic/');
              try {
                await launchUrl(url, webOnlyWindowName: '_blank');
              } catch (_) {}
            },
          ),
          Divider(color: AppThemeService.instance.ivoire.withOpacity(0.10)),
          ListTile(leading: const Icon(Icons.smart_toy, color: Color(0xFFE0A82E)), title: const Text('IA Guide - Charte & Modele', style: TextStyle(color: Color(0xFFE0A82E), fontSize:12)), onTap: ()=>context.go('/ia-guide')),
        ]),
      ),
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: const AppThemeService.instance.nuit2,
        selectedItemColor: const Color(0xFFE0A82E),
        unselectedItemColor: AppThemeService.instance.ivoire.withOpacity(0.54),
        type: BottomNavigationBarType.fixed,
        onTap: (i){
          var routes=['/', '/carte', '/dashboard', '/profil'];
          context.go(routes[i]);
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Accueil'),
          BottomNavigationBarItem(icon: Icon(Icons.map), label: 'Cites'),
          BottomNavigationBarItem(icon: Icon(Icons.dashboard), label: 'Board'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profil'),
        ],
      ),
      body: Stack(children:[
        widget.child,
        Positioned(bottom: 80, right: 16, child: FloatingActionButton.small(onPressed: ()=>context.go('/ia-guide'), backgroundColor: const Color(0xFFE0A82E), child: const Icon(Icons.smart_toy, color: Colors.black))),
      ]),
    );
  }
  Widget _item(BuildContext c, IconData ic, String label, String route)=> ListTile(leading: Icon(ic, color: AppThemeService.instance.ivoire.withOpacity(0.70), size:18), title: Text(label, style: TextStyle(color: AppThemeService.instance.ivoire.withOpacity(0.70), fontSize:12)), onTap: ()=>c.go(route));
}