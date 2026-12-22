import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/water_provider.dart';
import '../services/alarm_service.dart';
import '../screens/onboarding_screen.dart';
import '../screens/dashboard_screen.dart';
import '../screens/history_screen.dart';
import '../screens/alarms_screen.dart';
import '../screens/settings_screen.dart';
import '../screens/alarm_active_screen.dart';
import 'app_constants.dart';

class AppRouter extends StatelessWidget {
  const AppRouter({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<WaterProvider>(context);

    // CRITICAL: If an alarm is currently active, hijack the entire UI
    // and show the AlarmActiveScreen which has no navigation and cannot be bypassed.
    if (provider.isAlarmActive) {
      return const AlarmActiveScreen();
    }

    // Otherwise, route based on onboarding completion
    if (!provider.hasCompletedOnboarding) {
      return const OnboardingScreen();
    }

    return MainNavigationLayout(key: mainNavigationKey);
  }
}

final GlobalKey<MainNavigationLayoutState> mainNavigationKey =
    GlobalKey<MainNavigationLayoutState>();

class MainNavigationLayout extends StatefulWidget {
  const MainNavigationLayout({super.key});

  @override
  State<MainNavigationLayout> createState() => MainNavigationLayoutState();
}

class MainNavigationLayoutState extends State<MainNavigationLayout> with WidgetsBindingObserver {
  int _currentIndex = 0;

  void setTabIndex(int index) {
    if (index >= 0 && index < _screens.length) {
      setState(() {
        _currentIndex = index;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkPermissionsSilently();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (mounted) {
        final provider = Provider.of<WaterProvider>(context, listen: false);
        provider.notifyListeners();
        provider.syncWidgetsNow();
      }
    }
  }

  Future<void> _checkPermissionsSilently() async {
    final alarmService = AlarmService();
    final isGranted = await alarmService.checkPermissionStatus();
    if (!mounted) return;
    final provider = Provider.of<WaterProvider>(context, listen: false);
    await provider.syncNotificationPermissionFromOS(isGranted);
  }

  final List<Widget> _screens = const [
    DashboardScreen(),
    HistoryScreen(),
    AlarmsScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<WaterProvider>(context);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isEn = provider.language == 'en';

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Row(
          children: [
            Text(
              AppBrand.shout(provider.language),
              style: TextStyle(
                fontWeight: FontWeight.w900,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(width: 6),
            const Text(
              '💧',
              style: TextStyle(fontSize: 20),
            )
          ],
        ),
        backgroundColor: theme.appBarTheme.backgroundColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        actions: [
          IconButton(
            icon: Icon(
              Icons.info_outline_rounded,
              color: isDark ? Colors.grey.shade400 : Colors.grey,
            ),
            onPressed: () {
              showAboutDialog(
                context: context,
                applicationName: AppBrand.name(provider.language),
                applicationIcon: const Text('💧', style: TextStyle(fontSize: 32)),
                children: [
                  Text(
                    isEn
                        ? 'Go Sip is an intelligent hydration assistant that calculates personalized daily water goals based on your weight, age, and gender, keeping you hydrated with timely notifications.'
                        : 'İçsene, kilonuz, yaşınız ve cinsiyetinize özel su içme hedefleri belirleyen ve sizi düzenli aralıklarla uyararak hidrasyon dengenizi korumanızı sağlayan akıllı bir hatırlatıcıdır.',
                  ),
                ],
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: IndexedStack(
          index: _currentIndex,
          children: _screens,
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: isDark
                  ? Colors.black.withValues(alpha: 0.3)
                  : theme.colorScheme.primary.withValues(alpha: 0.05),
              blurRadius: 15,
              spreadRadius: 2,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          child: BottomNavigationBar(
            currentIndex: _currentIndex,
            onTap: (index) {
              setState(() {
                _currentIndex = index;
              });
            },
            type: BottomNavigationBarType.fixed,
            backgroundColor: theme.bottomNavigationBarTheme.backgroundColor,
            selectedItemColor: theme.bottomNavigationBarTheme.selectedItemColor,
            unselectedItemColor: theme.bottomNavigationBarTheme.unselectedItemColor,
            selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
            unselectedLabelStyle: const TextStyle(fontSize: 10),
            elevation: 0,
            items: [
              BottomNavigationBarItem(
                icon: const Icon(Icons.water_drop_outlined),
                activeIcon: const Icon(Icons.water_drop),
                label: isEn ? 'Dashboard' : 'Panel',
              ),
              BottomNavigationBarItem(
                icon: const Icon(Icons.history_toggle_off_rounded),
                activeIcon: const Icon(Icons.history_rounded),
                label: isEn ? 'History' : 'Günlük',
              ),
              BottomNavigationBarItem(
                icon: const Icon(Icons.notifications_active_outlined),
                activeIcon: const Icon(Icons.notifications_active_rounded),
                label: isEn ? 'Alarms' : 'Alarmlar',
              ),
              BottomNavigationBarItem(
                icon: const Icon(Icons.settings_outlined),
                activeIcon: const Icon(Icons.settings_rounded),
                label: isEn ? 'Settings' : 'Ayarlar',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
