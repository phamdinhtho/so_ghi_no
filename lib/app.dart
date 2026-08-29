import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/app_theme.dart';
import 'core/theme/context_ext.dart';
import 'features/contacts/contacts_screen.dart';
import 'features/overview/overview_screen.dart';
import 'features/settings/settings_screen.dart';
import 'providers/app_providers.dart';
import 'utils/reminder_schedule.dart';
import 'core/theme/app_icons.dart';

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
class _RootShell extends ConsumerStatefulWidget {
  const _RootShell();

  @override
  ConsumerState<_RootShell> createState() => _RootShellState();
}

class _RootShellState extends ConsumerState<_RootShell> {
  AppLifecycleListener? _lifecycle;

  @override
  void initState() {
    super.initState();
    // A midnight timer scheduled before the process was suspended may never
    // fire, so recompute "today" whenever the app comes back. Without this the
    // overdue count can be a day stale after the phone has been asleep.
    _lifecycle = AppLifecycleListener(
      onResume: () => ref.read(currentDateProvider.notifier).refresh(),
    );

    // `listenManual` rather than `ref.listen` in `build`, because only this one
    // takes `fireImmediately` — and the **first** plan matters as much as the
    // changes: reopening the app after a week away is exactly when a stale
    // schedule most needs replacing.
    ref.listenManual<List<ReminderSlot>>(
      reminderPlanProvider,
      (previous, next) => _syncReminders(next),
      fireImmediately: true,
    );
  }

  @override
  void dispose() {
    _lifecycle?.dispose();
    super.dispose();
  }

  static const _screens = <Widget>[
    OverviewScreen(),
    ContactsScreen(),
    SettingsScreen(),
  ];

  static const _items = <NavigationDestination>[
    NavigationDestination(
      icon: Icon(AppIcons.tabOverview),
      selectedIcon: Icon(AppIcons.tabOverviewSelected),
      label: 'Tổng quan',
    ),
    NavigationDestination(
      icon: Icon(AppIcons.tabLedger),
      selectedIcon: Icon(AppIcons.tabLedgerSelected),
      label: 'Sổ nợ',
    ),
    NavigationDestination(
      icon: Icon(AppIcons.tabSettings),
      selectedIcon: Icon(AppIcons.tabSettingsSelected),
      label: 'Cài đặt',
    ),
  ];

  /// Pushes the reminder plan to the OS whenever it changes — `BF-RMD-01`.
  ///
  /// One listener at the root rather than a call after each write, and that is
  /// the point: `reminderPlanProvider` is derived from the same caches every
  /// screen reads, so recording a payment, deleting a contact, importing a whole
  /// new book or the clock passing midnight all arrive here by themselves. A
  /// per-write call is a list of call sites, and the one that gets forgotten is
  /// a notification chasing money already repaid (`BR-40`).
  void _syncReminders(List<ReminderSlot> plan) {
    // Fire-and-forget: the UI must not wait on the platform, and a scheduling
    // failure is not something the user can act on. The plan is recomputed from
    // scratch next time anything changes, so a dropped sync self-heals.
    ref.read(reminderServiceProvider).sync(plan).ignore();
  }

  @override
  Widget build(BuildContext context) {
    // The tab index is a provider, not local State, because screens need to send
    // the user to a *different* tab (the overview's "ghi khoản nợ đầu tiên"),
    // and a screen cannot reach its shell's State.
    final index = ref.watch(selectedTabProvider);

    return Scaffold(
      // IndexedStack, not a rebuild per tab: switching tabs keeps each screen's
      // scroll position, which matters most on the contact list.
      body: IndexedStack(index: index, children: _screens),
      // The hairline is drawn here rather than configured on the bar, because
      // `NavigationBarThemeData` has no border slot and the bar's own surface
      // colour is the same as the cards scrolling underneath it — without an
      // edge, a card that stops behind the bar looks like it merges into it.
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: context.colors.outlineSubtle)),
        ),
        child: NavigationBar(
          selectedIndex: index,
          destinations: _items,
          onDestinationSelected: (next) =>
              ref.read(selectedTabProvider.notifier).state = next,
        ),
      ),
    );
  }
}
