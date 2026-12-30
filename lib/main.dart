import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

import 'app.dart';
import 'core/app_theme_service.dart';
import 'core/supabase_config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Force le mode PATH (URLs propres sans #)
  usePathUrlStrategy();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: AppThemeService.instance.nuit,
    systemNavigationBarIconBrightness: Brightness.light,
  ));

  try {
    await Supabase.initialize(
      url: SupabaseConfig.url,
      anonKey: SupabaseConfig.anonKey,
      debug: false,
    );
  } catch (e) {
    runApp(_BootstrapError(error: e.toString()));
    return;
  }

  // Lien de recuperation mot de passe : capter la session dans le fragment
  // avant que le routeur ne l'efface de l'URL
  try {
    if (Uri.base.fragment.contains('access_token')) {
      await Supabase.instance.client.auth.getSessionFromUrl(Uri.base);
    }
  } catch (_) {}

  await AppThemeService.instance.load();
  runApp(const App());
}

class _BootstrapError extends StatelessWidget {
  const _BootstrapError({required this.error});
  final String error;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: const AppThemeService.instance.nuit,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.warning_amber_rounded,
                    color: Color(0xFFE0A82E), size: 64),
                const SizedBox(height: 20),
                Text(
                  'Initialisation Supabase échouée',
                  style: TextStyle(
                    color: AppThemeService.instance.ivoire,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Vérifie que la clé anon est bien renseignée dans supabase_config.dart',
                  style: TextStyle(color: AppThemeService.instance.ivoire.withOpacity(0.70), height: 1.5),
                ),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppThemeService.instance.ivoire.withOpacity(0.10),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: SelectableText(
                    error,
                    style: const TextStyle(
                      color: Color(0xFFFF8A80),
                      fontSize: 11,
                      fontFamily: 'monospace',
                    ),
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