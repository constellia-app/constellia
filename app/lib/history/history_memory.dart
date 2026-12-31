import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/painting.dart';

import '../analysis.dart';
import 'history_entry.dart';

class History {
  final _entries = <String, HistoryEntry>{};
  final _photos = <String, Uint8List>{};
  final _analyses = <String, String>{};

  static Future<History> open() async => History();

  Future<HistoryEntry> add(Analysis analysis) async {
    final entry = HistoryEntry.of(analysis, DateTime.now());
    _entries[entry.id] = entry;
    _photos[entry.id] = analysis.photo;
    _analyses[entry.id] = jsonEncode(analysis.toJson());
    return entry;
  }

  Future<List<HistoryEntry>> entries() async => _entries.values.toList()..sort((a, b) => b.id.compareTo(a.id));

  Future<Analysis> analysis(HistoryEntry entry) async =>
      Analysis.fromJson(jsonDecode(_analyses[entry.id]!) as Map<String, dynamic>, _photos[entry.id]!);

  Future<void> delete(HistoryEntry entry) async {
    _entries.remove(entry.id);
    _photos.remove(entry.id);
    _analyses.remove(entry.id);
  }

  ImageProvider thumbnail(HistoryEntry entry, int width) => ResizeImage(MemoryImage(_photos[entry.id]!), width: width);
}
