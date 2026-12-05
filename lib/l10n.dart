import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// All user-facing strings in Arabic and English.
///
/// Every UI label goes through [L10n.t]. Team names use the English name
/// from the ESPN overlay when available (Arabic fallback, never invented)
/// and analysis text stays as-is (Arabic).
class L10n {
  static const Map<String, Map<String, String>> _strings = {
    'appTitle': {
      'ar': 'نتائج وتحليلات وتوقعات',
      'en': 'Results, Analysis & Predictions',
    },
    'home': {'ar': 'الرئيسية', 'en': 'Home'},
    'results': {'ar': 'النتائج', 'en': 'Results'},
    'live': {'ar': 'مباشر', 'en': 'Live'},
    'predictions': {'ar': 'التوقعات', 'en': 'Predictions'},
    'news': {'ar': 'الأخبار', 'en': 'News'},
    'searchHint': {
      'ar': 'ابحث عن فريق أو بطولة...',
      'en': 'Search a team or competition…',
    },
    'all': {'ar': 'الكل', 'en': 'All'},
    'liveNow': {'ar': 'مباشر الآن', 'en': 'Live now'},
    'topPredictions': {'ar': 'أقوى التوقعات', 'en': 'Top predictions'},
    'todaysMatches': {'ar': 'مباريات اليوم', 'en': "Today's matches"},
    'latestResults': {'ar': 'أحدث النتائج', 'en': 'Latest results'},
    'noLiveNow': {
      'ar': 'لا توجد مباريات مباشرة الآن — تابع مباريات اليوم بالأسفل.',
      'en': 'No live matches right now — check today’s matches below.',
    },
    'noLivePull': {
      'ar': 'لا توجد مباريات مباشرة الآن.\nاسحب للتحديث.',
      'en': 'No live matches right now.\nPull to refresh.',
    },
    'noResults': {'ar': 'لا توجد نتائج مطابقة', 'en': 'No matching results'},
    'predictionsIntro': {
      'ar':
          'أقوى التوقعات مرتبة حسب ثقة النموذج. كل توقع تقدير ذكاء اصطناعي وليس نصيحة مراهنة.',
      'en':
          'Top predictions ranked by model confidence. Every prediction is an AI estimate, not betting advice.',
    },
    'expectedScore': {'ar': 'المتوقع', 'en': 'Predicted'},
    'aiDisclaimer': {
      'ar': 'توقع بالذكاء الاصطناعي — تقدير وليس نصيحة مراهنة.',
      'en': 'AI prediction — an estimate, not betting advice.',
    },
    'sourceNote': {
      'ar':
          'المصدر: بيانات الموقع + ESPN. التوقعات تقديرات ذكاء اصطناعي وليست نصائح مراهنة.',
      'en':
          'Source: website data + ESPN. Predictions are AI estimates, not betting advice.',
    },
    'sourceNoteDetail': {
      'ar':
          'المصدر: بيانات الموقع + ESPN. النتائج المعروضة من مصدر فعلي، وأي توقع هو تقدير ذكاء اصطناعي وليس نصيحة مراهنة.',
      'en':
          'Source: website data + ESPN. Results come from a real source; any prediction is an AI estimate, not betting advice.',
    },
    'kickoffNotPublished': {
      'ar': 'الموعد غير منشور',
      'en': 'Kickoff not published',
    },
    'finished': {'ar': 'انتهت', 'en': 'Full time'},
    'notStarted': {'ar': 'لم تبدأ', 'en': 'Not started'},
    'liveLabel': {'ar': 'مباشر', 'en': 'Live'},
    'round': {'ar': 'الجولة', 'en': 'Matchday'},
    'watchWhere': {'ar': 'أين تشاهد المباراة؟', 'en': 'Where to watch'},
    'notVerifiedBroadcaster': {
      'ar': 'لم نتحقق بعد من القناة الناقلة لهذه البطولة.',
      'en': 'We have not verified the broadcaster for this competition yet.',
    },
    'aiPrediction': {'ar': 'توقع الذكاء الاصطناعي', 'en': 'AI prediction'},
    'analysis': {'ar': 'التحليل', 'en': 'Analysis'},
    'preAnalysis': {'ar': 'تحليل ما قبل المباراة', 'en': 'Pre-match analysis'},
    'postAnalysis': {
      'ar': 'تحليل ما بعد المباراة',
      'en': 'Post-match analysis',
    },
    'kickoff': {'ar': 'انطلاق المباراة', 'en': 'Kickoff'},
    'standings': {'ar': 'الترتيب', 'en': 'Standings'},
    'matchesTab': {'ar': 'المباريات', 'en': 'Matches'},
    'topScorers': {'ar': 'الهدافون', 'en': 'Top scorers'},
    'scorers': {'ar': 'مسجلو الأهداف', 'en': 'Goalscorers'},
    'lineups': {'ar': 'التشكيل', 'en': 'Lineups'},
    'stats': {'ar': 'الإحصائيات', 'en': 'Statistics'},
    'starters': {'ar': 'الأساسيون', 'en': 'Starters'},
    'substitutes': {'ar': 'البدلاء', 'en': 'Substitutes'},
    'possession': {'ar': 'الاستحواذ', 'en': 'Possession'},
    'shots': {'ar': 'التسديدات', 'en': 'Shots'},
    'shotsOnTarget': {'ar': 'التسديدات على المرمى', 'en': 'Shots on target'},
    'corners': {'ar': 'الركنيات', 'en': 'Corners'},
    'goals': {'ar': 'الأهداف', 'en': 'Goals'},
    'assists': {'ar': 'التمريرات الحاسمة', 'en': 'Assists'},
    'played': {'ar': 'لعب', 'en': 'P'},
    'won': {'ar': 'فوز', 'en': 'W'},
    'drawn': {'ar': 'تعادل', 'en': 'D'},
    'lost': {'ar': 'خسارة', 'en': 'L'},
    'gf': {'ar': 'له', 'en': 'GF'},
    'ga': {'ar': 'عليه', 'en': 'GA'},
    'gd': {'ar': 'الفرق', 'en': 'GD'},
    'points': {'ar': 'النقاط', 'en': 'Pts'},
    'team': {'ar': 'الفريق', 'en': 'Team'},
    'player': {'ar': 'اللاعب', 'en': 'Player'},
    'notAvailable': {'ar': 'غير متاح حالياً', 'en': 'Not available yet'},
    'notAvailableStandings': {
      'ar': 'جدول الترتيب غير متاح لهذه البطولة حالياً.',
      'en': 'Standings are not available for this competition yet.',
    },
    'notAvailableScorers': {
      'ar': 'قائمة الهدافين غير متاحة لهذه البطولة حالياً.',
      'en': 'Top scorers are not available for this competition yet.',
    },
    'notAvailableDetail': {
      'ar':
          'تفاصيل إضافية (مسجلو الأهداف والتشكيل والإحصائيات) غير متاحة لهذه المباراة حالياً.',
      'en':
          'Extra details (goalscorers, lineups and stats) are not available for this match yet.',
    },
    'favorites': {'ar': 'المفضلة', 'en': 'Favorites'},
    'favoritesEmpty': {
      'ar': 'لم تتابع أي فريق بعد — اضغط على النجمة بجانب أي فريق لمتابعته.',
      'en': 'You are not following any team yet — tap the star next to any team to follow it.',
    },
    'favoritesOnly': {'ar': 'المفضلة فقط', 'en': 'Favorites only'},
    'language': {'ar': 'اللغة', 'en': 'Language'},
    'theme': {'ar': 'المظهر', 'en': 'Theme'},
    'darkTheme': {'ar': 'داكن', 'en': 'Dark'},
    'lightTheme': {'ar': 'فاتح', 'en': 'Light'},
    'refresh': {'ar': 'تحديث', 'en': 'Refresh'},
    'justNow': {'ar': 'الآن', 'en': 'Just now'},
    'loading': {'ar': 'جارٍ التحميل...', 'en': 'Loading…'},
    'retry': {'ar': 'إعادة المحاولة', 'en': 'Retry'},
    'noNews': {
      'ar': 'لا توجد أخبار حالياً — اسحب للتحديث.',
      'en': 'No news right now — pull to refresh.',
    },
    'allNews': {'ar': 'كل الأخبار', 'en': 'All news'},
    'followedNews': {'ar': 'أخبار فرقك', 'en': 'Your teams'},
    'loadError': {'ar': 'تعذر تحميل البيانات', 'en': 'Could not load data'},
    'predictionLabel': {'ar': 'التوقع', 'en': 'Prediction'},
    'homeWin': {'ar': 'فوز صاحب الأرض', 'en': 'Home win'},
    'draw': {'ar': 'تعادل', 'en': 'Draw'},
    'awayWin': {'ar': 'فوز الضيف', 'en': 'Away win'},
    'predictedScoreLabel': {'ar': 'النتيجة المتوقعة', 'en': 'Predicted score'},
    'followedMatches': {'ar': 'مباريات فرقك', 'en': 'Your teams’ matches'},
    'noFavoriteMatches': {
      'ar': 'لا توجد مباريات لفرقك المتابَعة في القائمة الحالية.',
      'en': 'No matches for your followed teams in the current list.',
    },
    'penalty': {'ar': 'ركلة جزاء', 'en': 'Penalty'},
    'ownGoal': {'ar': 'هدف عكسي', 'en': 'Own goal'},
    'standingsSource': {'ar': 'مصدر الترتيب: ESPN', 'en': 'Standings: ESPN'},
    'heroTitle': {
      'ar': 'نتائج • تحليلات • توقعات',
      'en': 'Results • Analysis • Predictions',
    },
    'heroSubtitle': {
      'ar': 'كل الدوريات العالمية والمنتخبات — أول بأول',
      'en': 'Every world league and national team — as it happens',
    },
  };

  static Iterable<String> get allKeys => _strings.keys;

  static String t(String key, bool isArabic) {
    final entry = _strings[key];
    if (entry == null) return key;
    return entry[isArabic ? 'ar' : 'en'] ?? entry['ar'] ?? key;
  }
}

/// Formats a kickoff time in the current language.
String formatKickoffText(DateTime? startsAt, bool isArabic) {
  if (startsAt == null) return L10n.t('kickoffNotPublished', isArabic);
  final local = startsAt.toLocal();
  final hh = local.hour.toString().padLeft(2, '0');
  final mm = local.minute.toString().padLeft(2, '0');
  return '${local.day}/${local.month} • $hh:$mm';
}

/// Relative time for news items ("5m ago" / "منذ 5 دقائق").
String relativeTime(DateTime dt, bool isArabic) {
  final diff = DateTime.now().difference(dt);
  if (diff.inMinutes < 1) return L10n.t('justNow', isArabic);
  if (diff.inMinutes < 60) {
    return isArabic
        ? 'منذ ${diff.inMinutes} دقيقة'
        : '${diff.inMinutes}m ago';
  }
  if (diff.inHours < 24) {
    return isArabic ? 'منذ ${diff.inHours} ساعة' : '${diff.inHours}h ago';
  }
  if (diff.inDays < 7) {
    return isArabic ? 'منذ ${diff.inDays} يوم' : '${diff.inDays}d ago';
  }
  return '${dt.day}/${dt.month}/${dt.year}';
}

/// App-wide language + theme state, persisted with shared_preferences.
///
/// Default language is the device locale (Arabic or English), falling
/// back to Arabic. Dark theme is the default.
class AppLocale extends ChangeNotifier {
  AppLocale();

  Locale _locale = const Locale('ar');
  ThemeMode _themeMode = ThemeMode.dark;
  bool _loaded = false;

  Locale get locale => _locale;
  ThemeMode get themeMode => _themeMode;
  bool get isArabic => _locale.languageCode == 'ar';
  bool get isDark => _themeMode == ThemeMode.dark;
  bool get loaded => _loaded;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final savedLang = prefs.getString('app_language');
    if (savedLang != null && (savedLang == 'ar' || savedLang == 'en')) {
      _locale = Locale(savedLang);
    } else {
      final device = WidgetsBinding.instance.platformDispatcher.locale;
      _locale = device.languageCode == 'en'
          ? const Locale('en')
          : const Locale('ar');
    }
    final savedTheme = prefs.getString('app_theme');
    _themeMode = savedTheme == 'light' ? ThemeMode.light : ThemeMode.dark;
    _loaded = true;
    notifyListeners();
  }

  Future<void> setLanguage(String code) async {
    if (code != 'ar' && code != 'en') return;
    if (_locale.languageCode == code) return;
    _locale = Locale(code);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('app_language', code);
    notifyListeners();
  }

  Future<void> toggleTheme() async {
    _themeMode =
        _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'app_theme',
      _themeMode == ThemeMode.light ? 'light' : 'dark',
    );
    notifyListeners();
  }
}
