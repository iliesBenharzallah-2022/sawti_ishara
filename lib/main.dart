import 'package:material_ui/material_ui.dart';

import 'core/app_constants.dart';
import 'core/app_theme.dart';
import 'screens/home_shell.dart';
import 'services/dictionary_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SawtiIsharaApp());
}

/// التطبيق الرئيسي "صوتي إشارة" (Sawti Ishara).
class SawtiIsharaApp extends StatelessWidget {
  final DictionaryService? dictionaryService;

  const SawtiIsharaApp({super.key, this.dictionaryService});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      locale: const Locale('ar', 'DZ'),
      supportedLocales: const [Locale('ar', 'DZ'), Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: HomeShell(dictionaryService: dictionaryService),
    );
  }
}
