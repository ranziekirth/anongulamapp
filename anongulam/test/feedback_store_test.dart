import 'package:flutter_test/flutter_test.dart';

import 'package:anongulam/data/feedback_store.dart';

Map<String, dynamic> row({
  String id = 'f1',
  Object? name = 'Maria',
  Object? email = 'maria@example.com',
  Object? rating = 5,
  Object? comment = 'Sarap!',
  String? createdAt,
}) {
  return {
    'id': id,
    'user_name': name,
    'user_email': email,
    'rating': rating,
    'comment': comment,
    'created_at': createdAt ?? DateTime.now().toUtc().toIso8601String(),
  };
}

void main() {
  group('parsing a feedback row', () {
    test('reads the fields the admin list shows', () {
      final entry = FeedbackEntry.fromRow(row());

      expect(entry.id, 'f1');
      expect(entry.displayName, 'Maria');
      expect(entry.rating, 5);
      expect(entry.comment, 'Sarap!');
      expect(entry.initial, 'M');
    });

    test('falls back to the email, then to Anonymous', () {
      expect(FeedbackEntry.fromRow(row(name: null)).displayName,
          'maria@example.com');
      expect(
        FeedbackEntry.fromRow(row(name: null, email: null)).displayName,
        'Anonymous',
      );
    });

    test('treats blank text as missing', () {
      // Supabase returns '' rather than null for a comment left empty.
      final entry = FeedbackEntry.fromRow(row(name: '  ', comment: ''));

      expect(entry.userName, isNull);
      expect(entry.comment, '');
      expect(entry.displayName, 'maria@example.com');
    });

    test('survives a row with nothing usable in it', () {
      final entry = FeedbackEntry.fromRow({'id': 42});

      expect(entry.id, '42');
      expect(entry.rating, 0);
      expect(entry.comment, '');
      expect(entry.displayName, 'Anonymous');
      expect(entry.initial, 'A');
    });
  });

  group('relative time', () {
    FeedbackEntry ago(Duration gap) => FeedbackEntry.fromRow(row(
          createdAt: DateTime.now().toUtc().subtract(gap).toIso8601String(),
        ));

    test('counts up through minutes, hours and days', () {
      expect(ago(const Duration(seconds: 20)).relativeTime, 'just now');
      expect(ago(const Duration(minutes: 5)).relativeTime, '5m ago');
      expect(ago(const Duration(hours: 3)).relativeTime, '3h ago');
      expect(ago(const Duration(days: 2)).relativeTime, '2d ago');
    });

    test('shows a date once a week has passed', () {
      final sent = DateTime.now().subtract(const Duration(days: 30));
      final entry = ago(const Duration(days: 30));

      expect(entry.relativeTime, '${sent.day}/${sent.month}/${sent.year}');
    });
  });
}
