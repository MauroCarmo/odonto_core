import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/config/supabase_config.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/providers/auth_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseConfig.initialize();

  runApp(const ProviderScope(child: OdontoCoreApp()));
}

class OdontoCoreApp extends ConsumerWidget {
  const OdontoCoreApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final corClinica =
        ref.watch(authProvider).perfil?.clinica.corPrimaria ?? '#0D9488';

    return MaterialApp.router(
      title: 'Gestão Odontológica',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.buildTheme(corClinica),
      routerConfig: router,
    );
  }
}
