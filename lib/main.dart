import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'controllers/app_controller.dart';
import 'screens/common.dart';
import 'screens/gpa_screen.dart';
import 'screens/home_screen.dart';
import 'screens/reminders_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/subjects_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final AppController controller = AppController();
  await controller.initialize();
  runApp(UniversityAssistantApp(controller: controller));
}

class UniversityAssistantApp extends StatelessWidget {
  const UniversityAssistantApp({super.key, required this.controller});
  final AppController controller;

  ThemeData _theme(Brightness brightness) {
    final bool dark = brightness == Brightness.dark;
    const Color seed = Color(0xFF5C8F83);
    final ColorScheme scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: brightness,
      surface: dark ? const Color(0xFF202B2B) : const Color(0xFFFAF9F5),
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      brightness: brightness,
      fontFamily: 'Arial',
      scaffoldBackgroundColor: dark ? const Color(0xFF172121) : const Color(0xFFF7F7F1),
      appBarTheme: AppBarTheme(
        backgroundColor: dark ? const Color(0xFF172121) : const Color(0xFFF7F7F1),
        foregroundColor: dark ? const Color(0xFFE9F0ED) : const Color(0xFF263B37),
        centerTitle: false,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: dark ? const Color(0xFF243130) : Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: dark ? Colors.white.withValues(alpha: .06) : const Color(0xFFE8EAE4),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: dark ? const Color(0xFF263534) : const Color(0xFFF3F4EF),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: brandTeal, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: brandTeal,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13))),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: dark ? const Color(0xFF202B2B) : Colors.white,
        indicatorColor: brandTeal.withValues(alpha: .16),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (Set<WidgetState> states) => TextStyle(
            fontSize: 11,
            fontWeight: states.contains(WidgetState.selected) ? FontWeight.w800 : FontWeight.w500,
          ),
        ),
      ),
      dividerTheme: DividerThemeData(color: dark ? Colors.white.withValues(alpha: .08) : const Color(0xFFE8EAE4)),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (BuildContext context, _) => MaterialApp(
        title: 'المساعد الجامعي الشامل',
        debugShowCheckedModeBanner: false,
        locale: const Locale('ar'),
        supportedLocales: const <Locale>[Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: _theme(Brightness.light),
        darkTheme: _theme(Brightness.dark),
        themeMode: controller.isDark ? ThemeMode.dark : ThemeMode.light,
        builder: (BuildContext context, Widget? child) => Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        ),
        home: _EntryGate(controller: controller),
      ),
    );
  }
}

class _EntryGate extends StatefulWidget {
  const _EntryGate({required this.controller});
  final AppController controller;

  @override
  State<_EntryGate> createState() => _EntryGateState();
}

class _EntryGateState extends State<_EntryGate> {
  late bool _locked;

  @override
  void initState() {
    super.initState();
    _locked = widget.controller.hasPin;
  }

  @override
  Widget build(BuildContext context) {
    return _locked
        ? PinLockScreen(controller: widget.controller, onUnlocked: () => setState(() => _locked = false))
        : MainShell(controller: widget.controller, onLock: () => setState(() => _locked = true));
  }
}

class PinLockScreen extends StatefulWidget {
  const PinLockScreen({super.key, required this.controller, required this.onUnlocked});
  final AppController controller;
  final VoidCallback onUnlocked;

  @override
  State<PinLockScreen> createState() => _PinLockScreenState();
}

class _PinLockScreenState extends State<PinLockScreen> {
  final TextEditingController _pin = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  void _unlock() {
    if (widget.controller.verifyPin(_pin.text)) {
      widget.onUnlocked();
    } else {
      setState(() {
        _error = 'الرمز غير صحيح، حاول مرة أخرى.';
        _pin.clear();
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Padding(
              padding: const EdgeInsets.all(26),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Container(
                    width: 82,
                    height: 82,
                    decoration: BoxDecoration(
                      color: brandTeal.withValues(alpha: .14),
                      borderRadius: BorderRadius.circular(26),
                    ),
                    child: const Icon(Icons.school_rounded, size: 42, color: brandTeal),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'المساعد الجامعي الشامل',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'أدخل الرمز السري لفتح التطبيق',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).hintColor),
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _pin,
                    autofocus: true,
                    obscureText: true,
                    maxLength: 4,
                    textAlign: TextAlign.center,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'الرمز السري',
                      errorText: _error,
                      counterText: '',
                      prefixIcon: const Icon(Icons.lock_outline),
                    ),
                    onSubmitted: (_) => _unlock(),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(onPressed: _unlock, child: const Text('فتح التطبيق')),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}

class MainShell extends StatefulWidget {
  const MainShell({super.key, required this.controller, required this.onLock});
  final AppController controller;
  final VoidCallback onLock;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;

  void _navigate(int index) => setState(() => _selectedIndex = index);

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = <Widget>[
      HomeScreen(controller: widget.controller, onNavigate: _navigate),
      SubjectsScreen(controller: widget.controller),
      RemindersScreen(controller: widget.controller),
      GpaScreen(controller: widget.controller),
      SettingsScreen(controller: widget.controller, onLock: widget.onLock),
    ];
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 18,
        title: Row(
          children: <Widget>[
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: brandTeal.withValues(alpha: .14),
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(Icons.school_rounded, color: brandTeal, size: 21),
            ),
            const SizedBox(width: 9),
            Flexible(
              child: Text(
                'المساعد الجامعي الشامل',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: <Widget>[
          IconButton(
            tooltip: widget.controller.isDark ? 'الوضع الفاتح' : 'الوضع الداكن',
            onPressed: widget.controller.toggleTheme,
            icon: Icon(widget.controller.isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
          ),
          if (widget.controller.hasPin)
            IconButton(tooltip: 'قفل التطبيق', onPressed: widget.onLock, icon: const Icon(Icons.lock_outline_rounded)),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: <Widget>[
          if (widget.controller.lastAlert != null)
            _AlertBanner(event: widget.controller.lastAlert!, onClose: widget.controller.dismissAlert),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 900),
                child: IndexedStack(index: _selectedIndex, children: pages),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _navigate,
        destinations: const <NavigationDestination>[
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'الرئيسية'),
          NavigationDestination(icon: Icon(Icons.menu_book_outlined), selectedIcon: Icon(Icons.menu_book_rounded), label: 'المواد'),
          NavigationDestination(icon: Icon(Icons.notifications_none), selectedIcon: Icon(Icons.notifications_active), label: 'المواعيد'),
          NavigationDestination(icon: Icon(Icons.calculate_outlined), selectedIcon: Icon(Icons.calculate_rounded), label: 'المعدل'),
          NavigationDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings_rounded), label: 'الإعدادات'),
        ],
      ),
    );
  }
}

class _AlertBanner extends StatelessWidget {
  const _AlertBanner({required this.event, required this.onClose});
  final Map<String, dynamic> event;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.fromLTRB(14, 6, 14, 0),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFF9A6F43).withValues(alpha: .14),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: <Widget>[
            const Icon(Icons.notifications_active_outlined, color: Color(0xFFB57A43)),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                'تذكير: ${event['title']} — ${event['kind']}',
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
              ),
            ),
            IconButton(visualDensity: VisualDensity.compact, onPressed: onClose, icon: const Icon(Icons.close, size: 18)),
          ],
        ),
      );
}
