import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import 'analysis.dart';
import 'history/history.dart';
import 'history_screen.dart';
import 'home_screen.dart';
import 'live_screen.dart';
import 'recognition/recognizer.dart';
import 'result_screen.dart';
import 'style.dart';

void main() {
  runApp(MaterialApp(
    title: 'Constellia',
    theme: theme,
    debugShowCheckedModeBanner: false,
    home: const ConstelliaApp(),
  ));
}

class ConstelliaApp extends StatefulWidget {
  const ConstelliaApp({super.key});

  @override
  State<ConstelliaApp> createState() => _ConstelliaAppState();
}

class _ConstelliaAppState extends State<ConstelliaApp> {
  final Future<Recognizer?> _recognizer = Recognizer.load().catchError((_) => null);
  final Future<History> _history = History.open();
  Uint8List? _photo;
  Analysis? _analysis;
  bool _analysing = false;
  History? _shownHistory;
  bool _fromHistory = false;

  Future<void> _pickPhoto(ImageSource source) async {
    final picked = await ImagePicker().pickImage(source: source);
    if (picked == null) {
      return;
    }
    await _openPhoto(await picked.readAsBytes());
  }

  Future<void> _openPhoto(Uint8List photo) async {
    setState(() {
      _photo = photo;
      _analysis = null;
      _analysing = true;
      _fromHistory = false;
    });
    try {
      final recognizer = await _recognizer;
      if (recognizer == null) {
        _tell("La reconnaissance marche seulement dans l'application du téléphone.");
        return;
      }
      final analysis = await recognizer.analyse(photo);
      if (!mounted || _photo != photo) {
        return;
      }
      if (analysis.constellations.isEmpty) {
        _tell('Aucune constellation trouvée sur cette photo.');
        return;
      }
      setState(() => _analysis = analysis);
      await _keep(analysis);
    } catch (_) {
      _tell("Impossible d'analyser cette photo.");
    } finally {
      if (mounted && _photo == photo) {
        setState(() => _analysing = false);
      }
    }
  }

  Future<void> _keep(Analysis analysis) async {
    try {
      await (await _history).add(analysis);
    } catch (_) {
      _tell("Cette analyse n'a pas pu être gardée dans l'historique.");
    }
  }

  Future<void> _openLiveMode() async {
    final recognizer = await _recognizer;
    if (recognizer == null) {
      _tell("La reconnaissance marche seulement dans l'application du téléphone.");
      return;
    }
    if (!mounted) {
      return;
    }
    final route = MaterialPageRoute<Uint8List>(builder: (_) => LiveScreen(recognizer: recognizer));
    final photo = await Navigator.of(context).push(route);
    if (photo != null) {
      await _openPhoto(photo);
    }
  }

  void _tell(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _showExample() async {
    final photo = (await rootBundle.load(examplePhoto)).buffer.asUint8List();
    final json = jsonDecode(await rootBundle.loadString(exampleAnalysis)) as Map<String, dynamic>;
    setState(() {
      _photo = photo;
      _analysis = Analysis.fromJson(json, photo);
      _analysing = false;
      _fromHistory = false;
    });
  }

  Future<void> _showHistory() async {
    try {
      final history = await _history;
      setState(() => _shownHistory = history);
    } catch (_) {
      _tell("L'historique n'a pas pu être ouvert.");
    }
  }

  Future<void> _openEntry(HistoryEntry entry) async {
    try {
      final analysis = await _shownHistory!.analysis(entry);
      setState(() {
        _photo = analysis.photo;
        _analysis = analysis;
        _analysing = false;
        _fromHistory = true;
      });
    } catch (_) {
      _tell("Cette analyse n'a pas pu être rouverte.");
    }
  }

  @override
  Widget build(BuildContext context) {
    final photo = _photo;
    final history = _shownHistory;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: maxWidth),
            child: photo != null
                ? ResultScreen(
                    photo: photo,
                    analysis: _analysis,
                    analysing: _analysing,
                    back: () => setState(() {
                      _photo = null;
                      _analysing = false;
                      if (!_fromHistory) {
                        _shownHistory = null;
                      }
                    }),
                    newPhoto: () => _pickPhoto(ImageSource.gallery),
                  )
                : history != null
                    ? HistoryScreen(
                        history: history,
                        open: _openEntry,
                        back: () => setState(() => _shownHistory = null),
                      )
                    : HomeScreen(
                        takePhoto: () => _pickPhoto(ImageSource.camera),
                        pickPhoto: () => _pickPhoto(ImageSource.gallery),
                        showExample: _showExample,
                        showHistory: _showHistory,
                        liveMode: kIsWeb ? null : _openLiveMode,
                      ),
          ),
        ),
      ),
    );
  }
}
