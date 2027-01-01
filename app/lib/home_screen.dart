import 'package:flutter/material.dart';

import 'style.dart';

const bannerRatio = 0.8;
const bannerAlignment = Alignment(-0.61, 0);

class HomeScreen extends StatelessWidget {
  final VoidCallback? takePhoto;
  final VoidCallback? pickPhoto;
  final VoidCallback? showExample;
  final VoidCallback? showHistory;
  final VoidCallback? liveMode;

  const HomeScreen(
      {super.key,
      required this.takePhoto,
      required this.pickPhoto,
      required this.showExample,
      required this.showHistory,
      this.liveMode});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: ClipRect(
            child: OverflowBox(maxHeight: double.infinity, alignment: Alignment.bottomCenter, child: bannerImage()),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(28, 8, 28, 36),
          child: Column(
            children: [
              whiteLogo(44),
              const SizedBox(height: 12),
              const Text(
                'Reconnaît les constellations sur une photo du ciel et donne le nom de chaque étoile.',
                textAlign: TextAlign.center,
                style: TextStyle(color: softText, fontSize: 15, height: 1.4),
              ),
              const SizedBox(height: 32),
              FilledButton.icon(
                onPressed: takePhoto,
                icon: const Icon(Icons.photo_camera_outlined),
                label: const Text('Prendre une photo'),
              ),
              if (liveMode != null) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: liveMode,
                  icon: const Icon(Icons.videocam_outlined),
                  label: const Text('Mode direct'),
                ),
              ],
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: pickPhoto,
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('Choisir une photo'),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextButton(onPressed: showExample, child: const Text('Voir un exemple')),
                  TextButton.icon(
                    onPressed: showHistory,
                    icon: const Icon(Icons.history),
                    label: const Text('Historique'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget bannerImage() {
    return AspectRatio(
      aspectRatio: bannerRatio,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(banner, fit: BoxFit.cover, alignment: bannerAlignment),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [darkBlue, Colors.transparent, Colors.transparent, darkBlue],
                stops: [0, 0.15, 0.6, 1],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
