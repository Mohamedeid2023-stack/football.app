import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

/// Normalizes a team name into a stable key for favorites matching.
/// Arabic and Latin letters are both kept; case and punctuation are
/// dropped. The same team starred under its Arabic name and its English
/// name maps to two different keys, so starring stores both variants.
String normalizeTeamKey(String name) {
  return name
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9\u0600-\u06ff]'), '');
}

/// Followed teams and leagues, persisted locally with shared_preferences.
///
/// A team is stored under every name variant we know (Arabic + English),
/// so a team starred from a seed row still matches its ESPN row and
/// vice versa.
class FavoritesStore extends ChangeNotifier {
  FavoritesStore();

  Set<String> _teamKeys = <String>{};
  Set<String> _leagueKeys = <String>{};

  Set<String> get teamKeys => Set.unmodifiable(_teamKeys);
  Set<String> get leagueKeys => Set.unmodifiable(_leagueKeys);

  bool get hasFavorites => _teamKeys.isNotEmpty || _leagueKeys.isNotEmpty;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _teamKeys = (prefs.getStringList('fav_teams') ?? const []).toSet();
    _leagueKeys = (prefs.getStringList('fav_leagues') ?? const []).toSet();
    notifyListeners();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('fav_teams', _teamKeys.toList());
    await prefs.setStringList('fav_leagues', _leagueKeys.toList());
  }

  /// All normalized keys a match's home/away teams could be stored under.
  static Set<String> keysForMatch(FootballMatch m) {
    final keys = <String>{
      normalizeTeamKey(m.home),
      normalizeTeamKey(m.away),
    };
    if (m.homeEn != null) keys.add(normalizeTeamKey(m.homeEn!));
    if (m.awayEn != null) keys.add(normalizeTeamKey(m.awayEn!));
    keys.remove('');
    return keys;
  }

  /// All normalized keys for one side of a match (home or away).
  static Set<String> keysForTeam(FootballMatch m, bool home) {
    final keys = <String>{
      normalizeTeamKey(home ? m.home : m.away),
    };
    final en = home ? m.homeEn : m.awayEn;
    if (en != null) keys.add(normalizeTeamKey(en));
    keys.remove('');
    return keys;
  }

  bool isTeamFollowed(FootballMatch m, bool home) {
    return keysForTeam(m, home).any(_teamKeys.contains);
  }

  bool isMatchFollowed(FootballMatch m) {
    if (_leagueKeys.contains(m.leagueKey)) return true;
    return keysForMatch(m).any(_teamKeys.contains);
  }

  bool isLeagueFollowed(String leagueKey) =>
      _leagueKeys.contains(leagueKey);

  Future<void> toggleTeam(FootballMatch m, bool home) async {
    final keys = keysForTeam(m, home);
    if (keys.any(_teamKeys.contains)) {
      _teamKeys.removeAll(keys);
    } else {
      _teamKeys.addAll(keys);
    }
    await _save();
    notifyListeners();
  }

  Future<void> toggleLeague(String leagueKey) async {
    if (_leagueKeys.contains(leagueKey)) {
      _leagueKeys.remove(leagueKey);
    } else {
      _leagueKeys.add(leagueKey);
    }
    await _save();
    notifyListeners();
  }

  /// Matches of followed teams/leagues, in the given order.
  List<FootballMatch> followedMatches(List<FootballMatch> all) {
    return all.where(isMatchFollowed).toList();
  }

  /// Whether a news headline mentions any followed team (checks both
  /// the stored keys and the raw names, case-insensitively).
  bool headlineMentionsFollowed(String headline) {
    if (_teamKeys.isEmpty) return false;
    final norm = normalizeTeamKey(headline);
    for (final key in _teamKeys) {
      if (key.length > 3 && norm.contains(key)) return true;
    }
    return false;
  }
}
