import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/app_settings.dart';
import '../data/app_strings.dart';
import '../data/bug_report_store.dart';
import '../data/feedback_store.dart';
import '../data/notification_store.dart';
import '../data/sound_effects.dart';
import '../theme/app_theme.dart';
import '../widgets/feedback_alert.dart';
import '../widgets/menu_widgets.dart';
import 'add_dish_screen.dart';
import 'browse_screen.dart';
import 'home_screen.dart';
import 'login_screen.dart';
import 'menu/admin_feedback_screen.dart';
import 'profile_screen.dart';
import 'roulette_screen.dart';

/// Bottom-navigation shell. Each tab lives in its own file.
class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  /// Tab indexes other screens navigate to by name.
  static const homeTab = 0;
  static const browseTab = 1;

  /// Set while the shell is on screen. Lets a pushed screen switch tabs —
  /// see [openTab].
  static void Function(int index)? _selectTab;

  /// Closes whatever is stacked over the shell and opens [index].
  ///
  /// This is how a tapped notification reaches a tab: it is several routes deep
  /// inside the Menu, so it has to come back to the shell before the tab it
  /// wants can be shown.
  static void openTab(BuildContext context, int index) {
    Navigator.of(context).popUntil((route) => route.isFirst);
    _selectTab?.call(index);
  }

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  /// The four tabs, built fresh on every build.
  ///
  /// Deliberately not `const`: a const widget is the same instance every time,
  /// and Flutter skips rebuilding a subtree whose widget has not changed. New
  /// instances are what let a tab pick up a language change while it is open —
  /// each tab keeps its state, it just reads its text again. Nothing here is
  /// expensive to rebuild.
  ///
  /// Each is wrapped in a [TickerMode] that is off unless its tab is the one
  /// showing. An IndexedStack builds and keeps all four alive, and without
  /// this the tabs nobody is looking at go on running their timers and
  /// animations — the Home banner in particular kept sliding itself, driving
  /// frames for a screen that was not being painted.
  List<Widget> get _tabs {
    final tabs = [
      HomeScreen(),
      BrowseScreen(),
      RouletteTab(),
      ProfileScreen(),
    ];
    return [
      for (int i = 0; i < tabs.length; i++)
        TickerMode(enabled: i == _currentIndex, child: tabs[i]),
    ];
  }

  int _currentIndex = 0;

  StreamSubscription<AuthState>? _authWatch;

  /// Index of the Menu tab — where the unread-feedback dot is shown.
  static const _menuTab = 3;

  bool get _isAdmin =>
      Supabase.instance.client.auth.currentUser?.userMetadata?['role'] ==
      'admin';

  @override
  void initState() {
    super.initState();
    // Admins get the live count of feedback they have not read, plus the
    // popup when a new one lands. Does nothing for a normal account.
    FeedbackStore.startAdminWatch();
    BugReportStore.startAdminWatch();

    MainScreen._selectTab = _showTab;

    // Every tab here assumes an account. When the session ends — expired,
    // signed out on another device — go back to sign-in instead of sitting
    // here looking signed in while anything that saves is refused.
    _authWatch = Supabase.instance.client.auth.onAuthStateChange.listen(
      (state) {
        if (state.event == AuthChangeEvent.signedOut) _returnToLogin();
      },
      onError: (Object _) {
        // A retryable refresh failure. The session is still there; leave it.
      },
    );
  }

  @override
  void dispose() {
    if (MainScreen._selectTab == _showTab) MainScreen._selectTab = null;
    _authWatch?.cancel();
    super.dispose();
  }

  void _returnToLogin() {
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  void _showTab(int index) {
    if (!mounted) return;
    setState(() => _currentIndex = index);
  }

  void _onTabTapped(int index) {
    SoundEffects.tap();
    setState(() => _currentIndex = index);

    // Cheap safety net: if the realtime message never arrived, opening the
    // Menu still puts the right number behind the dot.
    if (index == _menuTab) {
      FeedbackStore.refreshUnread();
      BugReportStore.refreshUnread();
    }
  }

  void _openFeedback() {
    setState(() => _currentIndex = _menuTab);
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const AdminFeedbackScreen()),
    );
  }

  Future<void> _openAddDish() async {
    final added = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const AddDishScreen()),
    );
    if (added == true && mounted) {
      // Rebuild so Home and Browse pick up the new dish from the store.
      setState(() {});
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Dish added!')));
    }
  }

  /// Menu icon, carrying the red dot while there is something unread behind it:
  /// notifications for anyone, plus feedback and bug reports for an admin —
  /// those two counts stay at 0 on a normal account.
  Widget _buildMenuIcon() {
    return AnimatedBuilder(
      animation: Listenable.merge([
        NotificationStore.unread,
        FeedbackStore.unread,
        BugReportStore.unread,
      ]),
      builder: (context, icon) => UnreadDot(
        show: NotificationStore.unread.value > 0 ||
            FeedbackStore.unread.value > 0 ||
            BugReportStore.unread.value > 0,
        ringColor: Colors.white,
        child: icon!,
      ),
      child: const Icon(Icons.menu_rounded),
    );
  }

  @override
  Widget build(BuildContext context) {
    // The shell is a pushed route, so the app-wide rebuild in `main.dart` never
    // reaches it — without this, changing the language in Settings leaves the
    // tabs and the bar below them in the old one until something else redraws
    // them. Listening here covers the shell and all four tabs at once.
    return ValueListenableBuilder<AppLanguage>(
      valueListenable: AppSettings.language,
      builder: (context, _, __) => Scaffold(
        body: Stack(
          // Tabs keep the full-size constraints they had before the banner was
          // stacked over them.
          fit: StackFit.expand,
          children: [
            IndexedStack(index: _currentIndex, children: _tabs),
            // Admin-only "someone just wrote in" banner, over every tab.
            if (_isAdmin) AdminFeedbackAlert(onOpen: _openFeedback),
          ],
        ),
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: _onTabTapped,
          type: BottomNavigationBarType.fixed,
          items: [
            BottomNavigationBarItem(
              icon: const Icon(Icons.home_outlined),
              activeIcon: const Icon(Icons.home_rounded),
              label: tr('nav.home'),
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.menu_book_outlined),
              activeIcon: const Icon(Icons.menu_book_rounded),
              label: tr('nav.browse'),
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.casino_outlined),
              activeIcon: const Icon(Icons.casino_rounded),
              label: tr('nav.roulette'),
            ),
            BottomNavigationBarItem(
              icon: _buildMenuIcon(),
              activeIcon: _buildMenuIcon(),
              label: tr('nav.menu'),
            ),
          ],
        ),
        floatingActionButton: _currentIndex == 0 && _isAdmin
            ? FloatingActionButton.extended(
                onPressed: _openAddDish,
                backgroundColor: AppTheme.primary,
                foregroundColor: Colors.white,
                elevation: 6,
                label: const Text(
                  'Add Ulam',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
                icon: const Icon(Icons.add_rounded, size: 22),
              )
            : null,
        floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      ),
    );
  }
}
