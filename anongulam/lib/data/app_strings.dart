import 'app_settings.dart';

/// The languages the app can be shown in. Taglish is the default because it is
/// how most people here actually order dinner.
enum AppLanguage {
  taglish('taglish', 'Taglish', 'Halong English at Tagalog'),
  english('en', 'English', 'Full English'),
  tagalog('tl', 'Tagalog', 'Buong Tagalog');

  final String code;
  final String label;
  final String description;

  const AppLanguage(this.code, this.label, this.description);
}

/// Translated text for the app, keyed by a short id.
///
/// Each entry lists its three versions in [AppLanguage] order —
/// `[taglish, english, tagalog]` — so adding a line means writing all three
/// next to each other instead of hunting through separate files.
///
/// Screens read this through [tr]; the whole app is rebuilt when the language
/// changes (see `main.dart`), so switching takes effect immediately.
const Map<String, List<String>> _dictionary = {
  // ── Bottom navigation ──────────────────────────────────────────────
  'nav.home': ['Home', 'Home', 'Tahanan'],
  'nav.browse': ['Browse', 'Browse', 'Tingnan'],
  'nav.roulette': ['Roulette', 'Roulette', 'Ruleta'],
  'nav.menu': ['Menu', 'Menu', 'Menu'],

  // ── Menu tab ───────────────────────────────────────────────────────
  'menu.title': ['Menu', 'Menu', 'Menu'],
  'menu.favorites': ['Mga Favorite Ko', 'My Favorites', 'Mga Paborito Ko'],
  'menu.account': ['Account', 'Account', 'Account'],
  'menu.info': ['Info', 'Info', 'Impormasyon'],
  'menu.guest': ['Guest', 'Guest', 'Bisita'],
  'menu.notSignedIn': ['Hindi naka-sign in', 'Not signed in', 'Hindi naka-sign in'],
  'menu.profile': ['Profile', 'Profile', 'Profile'],
  'menu.profileSub': [
    'I-edit ang info at photo mo',
    'Edit your info & photo',
    'I-edit ang iyong impormasyon at larawan',
  ],
  'menu.settings': ['Settings', 'Settings', 'Mga Setting'],
  'menu.settingsSub': [
    'Password, language at iba pa',
    'Password, language & more',
    'Password, wika at iba pa',
  ],
  'menu.notifications': ['Notifications', 'Notifications', 'Mga Abiso'],
  'menu.notificationsSub': [
    'Mga na-save at bagong ulam',
    'Saved dishes and new ulam',
    'Mga naimbak at bagong ulam',
  ],
  'menu.seeAll': ['Lahat', 'See all', 'Lahat'],
  'fav.saved': [
    'Naka-save sa favorites!',
    'Saved to favorites!',
    'Naka-save sa mga paborito!',
  ],
  'fav.variantOf': [
    'Variant ng {dish}',
    'Variant of {dish}',
    'Baryasyon ng {dish}',
  ],
  'fav.removed': [
    'Inalis sa favorites.',
    'Removed from favorites.',
    'Inalis sa mga paborito.',
  ],
  'menu.noFavorites': [
    'Wala ka pang favorite. Pindutin ang ❤ sa isang ulam.',
    'No favorites yet. Tap the ❤ on any dish to save it.',
    'Wala ka pang paborito. Pindutin ang ❤ sa isang ulam.',
  ],
  'menu.about': ['About', 'About', 'Tungkol Dito'],
  'menu.aboutSub': ['Version 1.0.0 — Beta', 'Version 1.0.0 — Beta', 'Bersyon 1.0.0 — Beta'],
  'menu.privacy': ['Privacy Policy', 'Privacy Policy', 'Patakaran sa Privacy'],
  'menu.privacySub': [
    'Paano namin hinahawakan ang data mo',
    'How we handle your data',
    'Paano namin pinangangalagaan ang iyong datos',
  ],
  'menu.help': ['Help & FAQ', 'Help & FAQ', 'Tulong at FAQ'],
  'menu.helpSub': [
    'May tanong? Nandito kami.',
    'Got questions? We got you.',
    'May katanungan? Nandito kami.',
  ],
  'menu.feedback': ['Feedback', 'Feedback', 'Puna'],
  'menu.feedbackSub': [
    'I-rate ang app at mag-comment',
    'Rate the app & send comments',
    'Bigyan ng marka ang app at magpadala ng puna',
  ],
  'menu.logout': ['Log Out', 'Log Out', 'Mag-log Out'],
  'menu.logoutSub': [
    'Kita tayo sa susunod na kain!',
    'See you next meal time!',
    'Hanggang sa muli nating kainan!',
  ],
  'menu.logoutConfirm': [
    'Saan ka na pupunta? Sigurado ka bang mag-log out?',
    'Leaving already? Are you sure you want to log out?',
    'Saan ka na pupunta? Sigurado ka bang mag-lo-log out ka?',
  ],
  'menu.tagline': [
    'Para sa mga mahilig sa Pinoy food',
    'Made for Filipino food lovers',
    'Para sa mga mahilig sa pagkaing Pilipino',
  ],

  // ── Profile screen ─────────────────────────────────────────────────
  'profile.title': ['Profile', 'Profile', 'Profile'],
  'profile.accountInfo': ['Account Info', 'Account Info', 'Impormasyon ng Account'],
  'profile.username': ['USERNAME', 'USERNAME', 'USERNAME'],
  'profile.email': ['EMAIL', 'EMAIL', 'EMAIL'],
  'profile.tapPhoto': [
    'I-tap ang photo para palitan',
    'Tap the photo to change it',
    'Pindutin ang larawan upang palitan',
  ],
  'profile.changePhoto': ['Palitan ang Photo', 'Change Photo', 'Palitan ang Larawan'],
  'profile.editUsername': ['I-edit ang Username', 'Edit Username', 'Baguhin ang Username'],
  'profile.usernameSaved': [
    'Na-update na ang username!',
    'Username updated!',
    'Na-update na ang username!',
  ],
  'profile.emailLocked': [
    'Hindi mapapalitan ang email na ito.',
    'Your email address cannot be changed.',
    'Hindi mababago ang iyong email address.',
  ],
  'profile.gallery': ['Pumili sa gallery', 'Choose from gallery', 'Pumili mula sa gallery'],
  'profile.camera': ['Kumuha ng photo', 'Take a photo', 'Kumuha ng larawan'],
  'profile.removePhoto': ['Tanggalin ang photo', 'Remove photo', 'Alisin ang larawan'],
  'profile.photoSaved': [
    'Na-update na ang profile photo!',
    'Profile photo updated!',
    'Na-update na ang larawan sa profile!',
  ],
  'profile.photoRemoved': [
    'Natanggal na ang profile photo.',
    'Profile photo removed.',
    'Naalis na ang larawan sa profile.',
  ],
  'profile.photoFailed': [
    'Hindi na-upload ang photo. Subukan ulit.',
    'Could not upload the photo. Please try again.',
    'Hindi na-i-upload ang larawan. Subukan muli.',
  ],

  // ── Settings ───────────────────────────────────────────────────────
  'settings.title': ['Settings', 'Settings', 'Mga Setting'],
  'settings.preferences': ['Preferences', 'Preferences', 'Mga Kagustuhan'],
  'settings.app': ['App', 'App', 'App'],
  'settings.changePassword': ['Palitan ang Password', 'Change Password', 'Palitan ang Password'],
  'settings.changePasswordSub': [
    'I-update ang password mo',
    'Update your sign-in password',
    'I-update ang iyong password',
  ],
  'settings.deleteAccount': ['Burahin ang Account', 'Delete Account', 'Burahin ang Account'],
  'settings.deleteAccountSub': [
    'Permanenteng buburahin ang data mo',
    'Permanently remove your data',
    'Permanenteng aalisin ang iyong datos',
  ],
  'settings.pushNotifications': ['Push Notifications', 'Push Notifications', 'Mga Abiso'],
  'settings.pushNotificationsSub': [
    'Mga favorite at bagong ulam',
    'Favorites and new ulam',
    'Mga paborito at bagong ulam',
  ],
  'settings.soundEffects': ['Sound Effects', 'Sound Effects', 'Mga Tunog'],
  'settings.soundEffectsSub': [
    'Tunog ng roulette at mga tap',
    'Roulette spin and tap sounds',
    'Tunog ng ruleta at pagpindot',
  ],
  'settings.language': ['Language', 'Language', 'Wika'],
  'settings.languageChanging': [
    'Pinapalitan ang language…',
    'Changing language…',
    'Pinapalitan ang wika…',
  ],
  'settings.languageChanged': [
    'Naka-{language} na ang app!',
    'Language changed to {language}.',
    'Nakapalit na sa {language} ang app.',
  ],
  'settings.clearCache': ['Clear Cache', 'Clear Cache', 'Linisin ang Cache'],
  'settings.clearCacheSub': [
    'Magbakante ng storage sa mga larawan',
    'Free up storage used by images',
    'Magbakante ng imbakan na gamit ng mga larawan',
  ],
  'settings.checkUpdates': ['Check for Updates', 'Check for Updates', 'Tingnan ang Update'],

  // ── Notifications screen ───────────────────────────────────────────
  'notif.title': ['Notifications', 'Notifications', 'Mga Abiso'],
  'notif.recent': ['Kamakailan', 'Recent', 'Kamakailan'],
  'notif.offNote': [
    'Naka-off ang notifications. I-on ito sa Settings para makatanggap ng bago.',
    'Notifications are off. Turn them on in Settings to get new ones.',
    'Naka-off ang mga abiso. I-on ito sa Mga Setting upang makatanggap ng bago.',
  ],
  'notif.readAll': ['Basahin lahat', 'Read all', 'Basahin lahat'],
  'notif.allRead': ['Nabasa na lahat.', 'All caught up.', 'Nabasa na lahat.'],
  'notif.empty': ['Wala pang notification', 'No notifications yet', 'Wala pang abiso'],
  'notif.emptySub': [
    'Mag-save ng ulam sa favorites o maghintay ng bagong dagdag na ulam.',
    'Save an ulam to your favorites, or wait for a new dish to be added.',
    'Mag-imbak ng ulam sa mga paborito o maghintay ng bagong ulam.',
  ],
  'notif.savedTitle': [
    'Naka-save sa favorites',
    'Saved to favorites',
    'Naka-save sa mga paborito',
  ],
  'notif.savedBody': [
    'Nasa favorites mo na si {dish}. Tapikin para makita lahat.',
    '{dish} was added to your favorites. Tap to see them all.',
    'Naidagdag ang {dish} sa iyong mga paborito. Pindutin upang makita lahat.',
  ],
  'notif.newDishTitle': ['Bagong ulam', 'New dish added', 'Bagong ulam'],
  'notif.newDishBody': [
    'Nadagdag na si {dish} sa app. Tapikin para mag-browse.',
    '{dish} was added to the app. Tap to browse the dishes.',
    'Naidagdag na ang {dish} sa app. Pindutin upang mag-browse.',
  ],

  // ── Shared actions ─────────────────────────────────────────────────
  'common.cancel': ['Cancel', 'Cancel', 'Kanselahin'],
  'common.save': ['I-save', 'Save', 'I-save'],
  'common.delete': ['Burahin', 'Delete', 'Burahin'],
  'common.close': ['Isara', 'Close', 'Isara'],
  'common.tryAgain': [
    'May nagkamali. Subukan ulit.',
    'Something went wrong. Please try again.',
    'May nangyaring mali. Subukan muli.',
  ],
};

/// Looks up [key] in the current language.
///
/// An unknown key returns the key itself rather than throwing — a missing
/// translation should look wrong on screen, not crash the app.
String tr(String key) {
  final entry = _dictionary[key];
  if (entry == null) return key;
  final index = AppSettings.language.value.index;
  return index < entry.length ? entry[index] : entry.first;
}

/// [tr], with the `{placeholders}` in the text filled in — used where a line
/// mentions something the dictionary cannot know, like a dish name.
String trFill(String key, Map<String, String> values) {
  var text = tr(key);
  values.forEach((name, value) => text = text.replaceAll('{$name}', value));
  return text;
}
