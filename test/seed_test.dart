import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:football_app/data_service.dart';
import 'package:football_app/models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('seed file parses with real content', () async {
    final raw = await rootBundle.loadString('assets/data/seed.json');
    final data = SeedData.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    expect(data.matches.length, greaterThan(300));
    expect(data.broadcasters.length, greaterThan(10));
    final leagues = data.matches.map((m) => m.leagueKey).toSet();
    expect(leagues.length, 24);
    expect(
      data.matches.where((m) => m.prediction != null).length,
      greaterThan(10),
    );
    for (final m in data.matches) {
      expect(m.home.isNotEmpty, isTrue);
      expect(m.away.isNotEmpty, isTrue);
    }
  });

  test('competition names cover all keys', () {
    for (final c in kCompetitions) {
      expect(competitionName(c.key), isNot(c.key));
    }
    expect(kCompetitions.length, 24);
  });

  test('broadcaster fallback covers saudi and usa', () {
    expect(broadcasterFor('saudi', const []), isNotNull);
    expect(broadcasterFor('usa', const []), isNotNull);
    expect(broadcasterFor('unknown-league', const []), isNull);
  });

  test('ESPN event parses defensively', () {
    final event = <String, Object?>{
      'id': '123',
      'date': '2026-12-05T14:30:00Z',
      'competitions': <Object?>[
        <String, Object?>{
          'competitors': <Object?>[
            <String, Object?>{
              'homeAway': 'home',
              'score': '2',
              'team': <String, Object?>{'displayName': 'Chelsea'},
            },
            <String, Object?>{
              'homeAway': 'away',
              'score': '1',
              'team': <String, Object?>{'displayName': 'Liverpool'},
            },
          ],
          'status': <String, Object?>{
            'type': <String, Object?>{
              'state': 'post',
              'detail': 'Full Time',
            },
            'displayClock': "90'+5'",
          },
        },
      ],
    };
    final m = FootballMatch.fromEspnJson(event, 'england');
    expect(m, isNotNull);
    expect(m!.home, 'Chelsea');
    expect(m.homeScore, 2);
    expect(m.status, 'finished');
    expect(FootballMatch.fromEspnJson({}, 'england'), isNull);
    expect(
      FootballMatch.fromEspnJson({'competitions': []}, 'england'),
      isNull,
    );
  });

  test('merge replaces seed match with fresh score', () {
    const seed = FootballMatch(
      id: 1,
      leagueKey: 'england',
      home: 'Chelsea',
      away: 'Liverpool',
      status: 'upcoming',
    );
    const fresh = FootballMatch(
      id: 1000001,
      leagueKey: 'england',
      home: 'Chelsea',
      away: 'Liverpool',
      homeScore: 2,
      awayScore: 1,
      status: 'finished',
      source: 'espn',
    );
    final merged = FootballRepository.merge([seed], [fresh]);
    expect(merged.length, 1);
    expect(merged.first.homeScore, 2);
    expect(merged.first.id, 1); // keeps the seed id
    expect(merged.first.source, 'espn');
  });
}
