import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:football_app/l10n.dart';
import 'package:football_app/main.dart';
import 'package:football_app/models.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every localized string has Arabic and English', () {
    for (final key in L10n.allKeys) {
      final ar = L10n.t(key, true);
      final en = L10n.t(key, false);
      expect(ar.isNotEmpty, isTrue, reason: 'missing ar for $key');
      expect(en.isNotEmpty, isTrue, reason: 'missing en for $key');
      expect(ar, isNot(key), reason: 'no ar string for $key');
      expect(en, isNot(key), reason: 'no en string for $key');
    }
  });

  test('all 24 leagues have English names', () {
    expect(kCompetitions.length, 24);
    for (final c in kCompetitions) {
      expect(c.nameEn, isNotNull, reason: 'no EN name for ${c.key}');
      expect(c.nameEn!.isNotEmpty, isTrue);
      expect(competitionName(c.key, english: true), c.nameEn);
      expect(competitionName(c.key), c.nameAr);
    }
  });

  test('relative time formats in both languages', () {
    final now = DateTime.now();
    expect(relativeTime(now, true), 'الآن');
    expect(relativeTime(now, false), 'Just now');
    expect(
      relativeTime(now.subtract(const Duration(minutes: 5)), true),
      'منذ 5 دقيقة',
    );
    expect(
      relativeTime(now.subtract(const Duration(minutes: 5)), false),
      '5m ago',
    );
    expect(
      relativeTime(now.subtract(const Duration(hours: 3)), false),
      '3h ago',
    );
    expect(
      relativeTime(now.subtract(const Duration(days: 2)), true),
      'منذ 2 يوم',
    );
  });

  test('AppLocale loads saved language and theme', () async {
    SharedPreferences.setMockInitialValues({
      'app_language': 'ar',
      'app_theme': 'light',
    });
    final appLocale = AppLocale();
    await appLocale.load();
    expect(appLocale.isArabic, isTrue);
    expect(appLocale.isDark, isFalse);
  });

  test('AppLocale persists language and theme', () async {
    // Start from saved Arabic/dark so setLanguage('en') actually writes.
    SharedPreferences.setMockInitialValues({
      'app_language': 'ar',
      'app_theme': 'dark',
    });
    final appLocale = AppLocale();
    await appLocale.load();
    expect(appLocale.isArabic, isTrue);
    expect(appLocale.isDark, isTrue);

    await appLocale.setLanguage('en');
    expect(appLocale.locale, const Locale('en'));
    expect(appLocale.isArabic, isFalse);

    await appLocale.toggleTheme();
    expect(appLocale.isDark, isFalse);

    // A fresh instance reads the persisted values.
    final reloaded = AppLocale();
    await reloaded.load();
    expect(reloaded.locale, const Locale('en'));
    expect(reloaded.isDark, isFalse);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('app_language'), 'en');
    expect(prefs.getString('app_theme'), 'light');
  });

  testWidgets('language toggle switches UI strings', (tester) async {
    SharedPreferences.setMockInitialValues({'app_language': 'ar'});
    final appLocale = AppLocale();
    await appLocale.load();

    await tester.pumpWidget(
      MaterialApp(
        locale: appLocale.locale,
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: ListenableBuilder(
          listenable: appLocale,
          builder: (_, _) => Scaffold(
            appBar: AppBar(
              actions: [
                LanguageMenuButton(appLocale: appLocale),
                ThemeToggleButton(appLocale: appLocale),
              ],
            ),
            body: Center(
              child: Text(L10n.t('news', appLocale.isArabic)),
            ),
          ),
        ),
      ),
    );

    expect(find.text('الأخبار'), findsOneWidget);
    expect(appLocale.isArabic, isTrue);

    await tester.tap(find.byIcon(Icons.language));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    expect(find.text('News'), findsOneWidget);
    expect(appLocale.locale, const Locale('en'));

    // Theme toggle flips dark/light.
    expect(appLocale.isDark, isTrue);
    await tester.tap(find.byIcon(Icons.light_mode));
    await tester.pumpAndSettle();
    expect(appLocale.isDark, isFalse);
  });
}
