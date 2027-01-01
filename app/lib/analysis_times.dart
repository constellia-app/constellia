import 'package:flutter/material.dart';

import 'star_card.dart';

const stepNames = {
  'detection': 'Détection des étoiles',
  'map': 'Carte des étoiles',
  'yolo': 'Recherche des constellations',
  'identification': 'Nom des étoiles',
};

class AnalysisTimes extends StatelessWidget {
  final Map<String, int> durations;

  const AnalysisTimes(this.durations, {super.key});

  @override
  Widget build(BuildContext context) {
    final total = durations.values.fold(0, (a, b) => a + b);
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(8, 4, 8, 12),
            child: Text("Durée de l'analyse", style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
          ),
          InfoTable(
            titles: const ['Étape', 'Durée'],
            rows: [
              for (final step in durations.entries) [stepNames[step.key] ?? step.key, '${step.value} ms'],
              ['Total', '$total ms'],
            ],
          ),
        ],
      ),
    );
  }
}
