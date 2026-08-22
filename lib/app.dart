import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/app_theme.dart';
import 'features/contacts/contacts_screen.dart';
import 'features/overview/overview_screen.dart';
import 'features/settings/settings_screen.dart';
import 'providers/app_providers.dart';

class SoGhiNoApp extends ConsumerWidget {
  const SoGhiNoApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Settings are read from sqflite, so the very first frame has no value yet.
    // Falling back to ThemeMode.system rather than blocking on a spinner: a
    // one-frame flash of the wrong theme is better than a splash screen, and
    // system is right for most users anyway.
    final themeMode =
        ref.watch(settingsProvider).valueOrNull?.themeMode ?? ThemeMode.system;

    return MaterialApp(
      title: 'Sổ Ghi Nợ',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      locale: const Locale('vi'),
      supportedLocales: const [Locale('vi'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const _RootShell(),
    );
  }
}

/// Bottom-nav shell. Tabs are added here; everything else is pushed with a
/// plain `Navigator.push(MaterialPageRoute(...))` — no router package.
class _RootShell extends StatefulWidget {
  const _RootShell();

  @override
  State<_RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<_RootShell> {
  int _index = 0;

  static const _screens = <Widget>[
    OverviewScreen(),
    ContactsScreen(),
    SettingsScreen(),
  ];

  static const _items = <NavigationDestination>[
    NavigationDestination(
      icon: Icon(Icons.pie_chart_outline),
      selectedIcon: Icon(Icons.pie_chart),
      label: 'Tổng quan',
    ),
    NavigationDestination(
      icon: Icon(Icons.menu_book_outlined),
      selectedIcon: Icon(Icons.menu_book),
      label: 'Sổ nợ',
    ),
    NavigationDestination(
      icon: Icon(Icons.settings_outlined),
      selectedIcon: Icon(Icons.settings),
      label: 'Cài đặt',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // IndexedStack, not a rebuild per tab: switching tabs keeps each screen's
      // scroll position, which matters most on the contact list.
      body: IndexedStack(index: _index, children: _screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        destinations: _items,
        onDestinationSelected: (index) => setState(() => _index = index),
      ),
    );
  }
}
