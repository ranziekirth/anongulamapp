import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'data/app_settings.dart';
import 'data/app_strings.dart';
import 'data/auth_debug.dart';
import 'data/banner_store.dart';
import 'data/dish_store.dart';
import 'data/favorite_store.dart';
import 'data/notification_store.dart';
import 'data/recommendation_log.dart';
import 'data/user_profile.dart';
import 'screens/splash_screen.dart';
import 'theme/app_theme.dart';

// TODO: Paste your Supabase credentials here (Project Settings -> API)
// The key can be either the new "publishable" key or the legacy "anon public" key.
const String supabaseUrl = 'https://zkbdffwyjnpcqogxupcq.supabase.co';
const String supabaseKey = 'sb_publishable_Hp8Lgs7LVhl_7aJ35OCFYQ_441akS9f';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: supabaseUrl,
    publishableKey: supabaseKey,
  );

  // Debug builds only: prints every auth event, and warns when this device's
  // clock is far enough off server time to make Supabase drop the session.
  AuthDebug.start();

  // Saved preferences first: the first frame should already be in the user's
  // language, not flash English and then switch.
  await AppSettings.init();

  await NotificationStore.init();

  await DishStore.init();

  // The home banners the admin uploaded, and the size / timing they set. Reads
  // the cached copy first, so a slow network delays nothing.
  await BannerStore.init();

  // Both of these read the dish list, so they come after it: favorites are
  // stored as ids and mean nothing until the dishes they point at are loaded.
  await FavoriteStore.init();

  // Anything the admin added since this device last looked becomes a "new dish"
  // notification. Never fires on a fresh install.
  await NotificationStore.syncNewDishes(DishStore.getAllDishes());

  // Keeps the name and avatar shown around the app tied to whoever is signed in.
  UserProfile.init();

  // Events queued while offline. Deliberately not awaited — an old log line
  // is never a reason to hold up the splash screen.
  unawaited(RecommendationLog.flushPending());

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );
  runApp(const AnongUlamApp());
}

class AnongUlamApp extends StatelessWidget {
  const AnongUlamApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Rebuilding on the language setting is what makes the choice in Settings
    // take effect everywhere at once — every screen reads its text through
    // `tr()` while it builds.
    return ValueListenableBuilder<AppLanguage>(
      valueListenable: AppSettings.language,
      builder: (context, _, __) => MaterialApp(
        title: 'Anong Ulam',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.theme,
        home: const SplashScreen(),
      ),
    );
  }
}