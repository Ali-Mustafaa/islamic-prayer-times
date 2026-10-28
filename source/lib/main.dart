import 'dart:io';

import 'package:android_alarm_manager_plus/android_alarm_manager_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'core/azan.dart';
import 'core/content.dart';
import 'core/prayer_calc.dart';
import 'core/settings.dart';
import 'core/strings.dart';
import 'ui/calendar_screen.dart';
import 'ui/home_screen.dart';
import 'ui/library_screen.dart';
import 'ui/settings_screen.dart';
import 'ui/taqibat_screen.dart';
import 'ui/theme.dart';
import 'ui/tools_screen.dart';

final navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final settings = await Settings.load();
  await Content.load();
  if (Platform.isAndroid) await AndroidAlarmManager.initialize();
  await initNotifications(onTap: (r) => _openPayload(r.payload));
  runApp(ChangeNotifierProvider.value(value: settings, child: const SalatiApp()));

  final launch = await launchPayload();
  if (launch != null) {
    stopAzan();
    WidgetsBinding.instance.addPostFrameCallback((_) => _openPayload(launch));
  }
  scheduleAll(settings);
}

/// Notification payloads look like `taqib:dhuhr`.
void _openPayload(String? payload) {
  stopAzan();
  if (payload == null || !payload.startsWith('taqib:')) return;
  final prayer = Prayer.values.byName(payload.substring(6));
  navigatorKey.currentState?.push(MaterialPageRoute(builder: (_) => TaqibatScreen(initial: prayer)));
}

class SalatiApp extends StatelessWidget {
  const SalatiApp({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Settings>();
    return MaterialApp(
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      title: tr('app', s.isAr),
      theme: buildTheme(false),
      darkTheme: buildTheme(true),
      themeMode: s.darkMode ? ThemeMode.dark : ThemeMode.light,
      locale: Locale(s.lang),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) => GlassBackground(dark: s.darkMode, child: child!),
      home: const Shell(),
    );
  }
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with WidgetsBindingObserver {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final s = context.read<Settings>();
      if (!s.onboarded) {
        await requestPermissions();
        await s.update((s) => s.onboarded = true);
        await scheduleAll(s);
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // a new day or time-zone change: refresh the alarms when the user comes back
    if (state == AppLifecycleState.resumed) scheduleAll(context.read<Settings>());
  }

  @override
  Widget build(BuildContext context) {
    final ar = context.watch<Settings>().isAr;
    const pages = [HomeScreen(), LibraryScreen(), ToolsScreen(), CalendarScreen(), SettingsScreen()];
    final items = [
      (Icons.home_rounded, tr('home', ar)),
      (Icons.menu_book_rounded, tr('library', ar)),
      (Icons.grid_view_rounded, tr('tools', ar)),
      (Icons.calendar_month_rounded, tr('calendar', ar)),
      (Icons.settings_rounded, tr('settings', ar)),
    ];
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: IndexedStack(index: _tab, children: pages),
      extendBody: true, // content scrolls on under the floating glass bar
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
          child: Glass(
            radius: 28,
            blur: 24,
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                for (var i = 0; i < items.length; i++)
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => setState(() => _tab = i),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              items[i].$1,
                              color: i == _tab ? scheme.primary : scheme.onSurface.withValues(alpha: 0.35),
                            ),
                            const SizedBox(height: 2),
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              height: 5,
                              width: i == _tab ? 14 : 0,
                              decoration: BoxDecoration(color: scheme.primary, borderRadius: BorderRadius.circular(4)),
                            ),
                            Text(
                              items[i].$2,
                              style: TextStyle(
                                fontSize: 10.5,
                                color: i == _tab ? scheme.primary : scheme.onSurface.withValues(alpha: 0.45),
                              ),
                            ),
                          ],
                        ),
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
