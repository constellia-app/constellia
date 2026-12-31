import 'dart:math';

import '../analysis.dart';

class HistoryEntry {
  final String id;
  final DateTime date;
  final List<String> constellations;
  final int stars;

  const HistoryEntry(this.id, this.date, this.constellations, this.stars);

  factory HistoryEntry.of(Analysis analysis, DateTime date) {
    final names = {
      for (final c in analysis.constellations)
        if (analysis.confirmed.contains(c.name)) c.name,
      for (final label in analysis.labels) label.name,
    };
    if (names.isEmpty) {
      names.addAll([for (final c in analysis.constellations) c.name]);
    }
    return HistoryEntry(entryId(date), date, names.toList(), analysis.stars.length);
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'date': date.toUtc().toIso8601String(),
    'constellations': constellations,
    'stars': stars,
  };

  factory HistoryEntry.fromJson(Map<String, dynamic> json) => HistoryEntry(
    json['id'] as String,
    DateTime.parse(json['date'] as String).toLocal(),
    (json['constellations'] as List).cast<String>(),
    json['stars'] as int,
  );
}

String entryId(DateTime date) {
  String digits(int value, int length) => value.toString().padLeft(length, '0');
  final random = Random().nextInt(0x10000).toRadixString(16).padLeft(4, '0');
  return '${digits(date.year, 4)}${digits(date.month, 2)}${digits(date.day, 2)}_'
      '${digits(date.hour, 2)}${digits(date.minute, 2)}${digits(date.second, 2)}_${digits(date.millisecond, 3)}_$random';
}
