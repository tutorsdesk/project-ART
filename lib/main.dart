import 'package:flutter/widgets.dart';

import 'app/app.dart';
import 'core/localization.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await loadLanguagePreference();
  runApp(const PathdanApp());
}
