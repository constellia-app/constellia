import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'style.dart';

class LiveScreen extends StatefulWidget {
  const LiveScreen({super.key});

  @override
  State<LiveScreen> createState() => _LiveScreenState();
}

class _LiveScreenState extends State<LiveScreen> with WidgetsBindingObserver {
  CameraController? _camera;
  String? _error;
  bool _paused = false;
  double _exposure = 0;
  double _minExposure = 0;
  double _maxExposure = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    _open();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    _camera?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final camera = _camera;
    if (state == AppLifecycleState.inactive && camera != null) {
      _paused = true;
      setState(() => _camera = null);
      camera.dispose();
    } else if (state == AppLifecycleState.resumed && _paused) {
      _paused = false;
      _open();
    }
  }

  Future<void> _open() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        setState(() => _error = "Ce téléphone n'a pas de caméra.");
        return;
      }
      final back = cameras.firstWhere((c) => c.lensDirection == CameraLensDirection.back, orElse: () => cameras.first);
      final camera = CameraController(back, ResolutionPreset.veryHigh,
          enableAudio: false, imageFormatGroup: ImageFormatGroup.yuv420);
      await camera.initialize();
      await camera.setFlashMode(FlashMode.off);
      _minExposure = await camera.getMinExposureOffset();
      _maxExposure = await camera.getMaxExposureOffset();
      if (!mounted) {
        await camera.dispose();
        return;
      }
      setState(() {
        _camera = camera;
        _error = null;
      });
    } catch (e) {
      final denied = e is CameraException && e.code.startsWith('CameraAccessDenied');
      if (mounted) {
        setState(() => _error = denied
            ? "Constellia n'a pas accès à la caméra. Autorise-la dans les réglages du téléphone."
            : 'La caméra ne peut pas être ouverte.');
      }
    }
  }

  Future<void> _setExposure(double value) async {
    setState(() => _exposure = value);
    await _camera?.setExposureOffset(value);
  }

  @override
  Widget build(BuildContext context) {
    final camera = _camera;
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: camera != null && camera.value.isInitialized
                  ? CameraPreview(camera)
                  : Padding(
                      padding: const EdgeInsets.all(32),
                      child: Text(_error ?? 'Ouverture de la caméra…',
                          textAlign: TextAlign.center, style: const TextStyle(color: softText)),
                    ),
            ),
            Positioned(
              top: 8,
              left: 8,
              child: IconButton(
                onPressed: () => Navigator.of(context).pop(),
                style: IconButton.styleFrom(backgroundColor: darkBlue.withValues(alpha: 0.75)),
                icon: const Icon(Icons.close),
                tooltip: 'Fermer',
              ),
            ),
            if (camera != null && _maxExposure > _minExposure)
              Positioned(left: 16, right: 16, bottom: 16, child: _controls()),
          ],
        ),
      ),
    );
  }

  Widget _controls() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(color: darkBlue.withValues(alpha: 0.75), borderRadius: BorderRadius.circular(24)),
      child: Row(
        children: [
          const Icon(Icons.brightness_6_outlined, size: 20, color: softText),
          Expanded(
            child: Slider(
              value: _exposure.clamp(_minExposure, _maxExposure),
              min: _minExposure,
              max: _maxExposure,
              onChanged: _setExposure,
            ),
          ),
        ],
      ),
    );
  }
}
