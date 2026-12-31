import 'dart:convert';
import 'dart:io';

import 'package:flutter/painting.dart';
import 'package:path_provider/path_provider.dart';

import '../analysis.dart';
import 'history_entry.dart';

class History {
  final Directory folder;

  History(this.folder);

  static Future<History> open() async {
    final documents = await getApplicationDocumentsDirectory();
    return History(Directory('${documents.path}/history'));
  }

  Directory _folderOf(HistoryEntry entry) => Directory('${folder.path}/${entry.id}');

  Future<HistoryEntry> add(Analysis analysis) async {
    final entry = HistoryEntry.of(analysis, DateTime.now());
    final entryFolder = _folderOf(entry);
    await entryFolder.create(recursive: true);
    await File('${entryFolder.path}/photo').writeAsBytes(analysis.photo);
    await File('${entryFolder.path}/analysis.json').writeAsString(jsonEncode(analysis.toJson()));
    await File('${entryFolder.path}/entry.json').writeAsString(jsonEncode(entry.toJson()));
    return entry;
  }

  Future<List<HistoryEntry>> entries() async {
    final entries = <HistoryEntry>[];
    if (!await folder.exists()) {
      return entries;
    }
    await for (final item in folder.list()) {
      try {
        final text = await File('${item.path}/entry.json').readAsString();
        entries.add(HistoryEntry.fromJson(jsonDecode(text) as Map<String, dynamic>));
      } catch (_) {
        continue;
      }
    }
    return entries..sort((a, b) => b.id.compareTo(a.id));
  }

  Future<Analysis> analysis(HistoryEntry entry) async {
    final entryFolder = _folderOf(entry);
    final photo = await File('${entryFolder.path}/photo').readAsBytes();
    final json = jsonDecode(await File('${entryFolder.path}/analysis.json').readAsString());
    return Analysis.fromJson(json as Map<String, dynamic>, photo);
  }

  Future<void> delete(HistoryEntry entry) async {
    await _folderOf(entry).delete(recursive: true);
  }

  ImageProvider thumbnail(HistoryEntry entry, int width) =>
      ResizeImage(FileImage(File('${_folderOf(entry).path}/photo')), width: width);
}
