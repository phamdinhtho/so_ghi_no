import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // `intl`'s locale data is not loaded by default, and DateFormat('dd/MM/yyyy')
  // with an explicit locale throws without it. Loading all locales here rather
  // than one: the cost is small and it means adding a language later doesn't
  // silently break date formatting.
  initializeDateFormatting();

  runApp(const ProviderScope(child: SoGhiNoApp()));
}
