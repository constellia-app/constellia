import 'package:flutter/material.dart';

import 'constellation_names.dart';
import 'history/history.dart';
import 'style.dart';

const thumbnailWidth = 320;
const thumbnailSize = 88.0;
const months = ['janv.', 'févr.', 'mars', 'avr.', 'mai', 'juin', 'juil.', 'août', 'sept.', 'oct.', 'nov.', 'déc.'];

String formatDate(DateTime date) =>
    '${date.day} ${months[date.month - 1]} ${date.year} à ${date.hour} h ${date.minute.toString().padLeft(2, '0')}';

String formatConstellations(List<String> names) =>
    names.isEmpty ? 'Aucune constellation' : names.map(frenchName).join(', ');

String formatStars(int stars) => switch (stars) {
  0 => 'Aucune étoile nommée',
  1 => '1 étoile nommée',
  _ => '$stars étoiles nommées',
};

class HistoryScreen extends StatefulWidget {
  final History history;
  final ValueChanged<HistoryEntry> open;
  final VoidCallback back;

  const HistoryScreen({super.key, required this.history, required this.open, required this.back});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<HistoryEntry>? _entries;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final entries = await widget.history.entries();
    if (mounted) {
      setState(() => _entries = entries);
    }
  }

  Future<void> _delete(HistoryEntry entry) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer cette analyse\u00a0?'),
        content: const Text("La photo et ses étoiles nommées seront effacées de l'historique."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Supprimer')),
        ],
      ),
    );
    if (sure != true) {
      return;
    }
    try {
      await widget.history.delete(entry);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text("Cette analyse n'a pas pu être supprimée.")));
      }
    }
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final entries = _entries;
    return Column(
      children: [
        Row(
          children: [
            IconButton(onPressed: widget.back, icon: const Icon(Icons.arrow_back)),
            const Expanded(
              child: Center(
                child: Text('Historique', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
              ),
            ),
            const SizedBox(width: 48),
          ],
        ),
        Expanded(
          child: switch (entries) {
            null => const Center(child: CircularProgressIndicator()),
            [] => const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'Tes analyses apparaîtront ici.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: softText),
                ),
              ),
            ),
            _ => ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: entries.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) => HistoryTile(
                entries[i],
                widget.history,
                onTap: () => widget.open(entries[i]),
                onDelete: () => _delete(entries[i]),
              ),
            ),
          },
        ),
      ],
    );
  }
}

class HistoryTile extends StatelessWidget {
  final HistoryEntry entry;
  final History history;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const HistoryTile(this.entry, this.history, {super.key, required this.onTap, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: cardBlue,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Row(
          children: [
            SizedBox(
              width: thumbnailSize,
              height: thumbnailSize,
              child: Image(image: history.thumbnail(entry, thumbnailWidth), fit: BoxFit.cover),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    formatConstellations(entry.constellations),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(formatStars(entry.stars), style: const TextStyle(color: softText)),
                  Text(formatDate(entry.date), style: const TextStyle(color: softText, fontSize: 12)),
                ],
              ),
            ),
            IconButton(
              onPressed: onDelete,
              tooltip: 'Supprimer',
              color: softText,
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ),
      ),
    );
  }
}
