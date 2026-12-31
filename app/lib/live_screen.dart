import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'analysis.dart';
import 'annotated_photo.dart';
import 'constellation_names.dart';
import 'recognition/camera_frame.dart';
import 'recognition/recognizer.dart';
import 'style.dart';

class LiveScreen extends StatefulWidget {
  final Recognizer recognizer;

  const LiveScreen({super.key, required this.recognizer});

  @override
  State<LiveScreen> createState() => _LiveScreenState();
}

class _LiveScreenState extends State<LiveScreen> with WidgetsBindingObserver {
  CameraController? _camera;
  String? _error;
  bool _paused = false;
  int _rotation = 0;
  Analysis? _last;
  bool _busy = false;
  bool _takingPhoto = false;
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
    final camera = _camera;
    if (camera != null) {
      _release(camera);
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final camera = _camera;
    if (state == AppLifecycleState.inactive && camera != null) {
      _paused = true;
      setState(() => _camera = null);
      _release(camera);
    } else if (state == AppLifecycleState.resumed && _paused) {
      _paused = false;
      _open();
    }
  }

  Future<void> _open() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        if (mounted) {
          setState(() => _error = "Ce téléphone n'a pas de caméra.");
        }
        return;
      }
      final back = cameras.firstWhere((c) => c.lensDirection == CameraLensDirection.back, orElse: () => cameras.first);
      final camera = CameraController(back, ResolutionPreset.veryHigh,
          enableAudio: false, imageFormatGroup: ImageFormatGroup.yuv420);
      await camera.initialize();
      await camera.setFlashMode(FlashMode.off);
      _minExposure = await camera.getMinExposureOffset();
      _maxExposure = await camera.getMaxExposureOffset();
      _rotation = back.sensorOrientation;
      if (!mounted) {
        await camera.dispose();
        return;
      }
      setState(() {
        _camera = camera;
        _error = null;
      });
      await camera.startImageStream(_analyse);
    } catch (e) {
      final denied = e is CameraException && e.code.startsWith('CameraAccessDenied');
      if (mounted) {
        setState(() => _error = denied
            ? "Constellia n'a pas accès à la caméra. Autorise-la dans les réglages du téléphone."
            : 'La caméra ne peut pas être ouverte.');
      }
    }
  }

  Future<void> _release(CameraController camera) async {
    if (camera.value.isStreamingImages) {
      await camera.stopImageStream();
    }
    await camera.dispose();
  }

  Future<void> _analyse(CameraImage image) async {
    if (_busy || _takingPhoto) {
      return;
    }
    _busy = true;
    try {
      final plane = image.planes.first;
      final frame =
          CameraFrame(Uint8List.fromList(plane.bytes), image.width, image.height, plane.bytesPerRow, _rotation);
      final analysis = await widget.recognizer.analyseFrame(frame);
      if (mounted) {
        setState(() => _last = analysis);
      }
    } catch (_) {
      _last = null;
    } finally {
      _busy = false;
    }
  }

  String _status() {
    final analysis = _last;
    if (_error != null) {
      return _error!;
    }
    if (analysis == null) {
      return "Vise le ciel : les constellations trouvées s'affichent en direct.";
    }
    if (analysis.confirmed.isEmpty) {
      return 'Aucune constellation reconnue pour le moment.';
    }
    return [for (final name in analysis.confirmed) frenchName(name)].join(' · ');
  }

  Future<void> _takePhoto() async {
    final camera = _camera;
    if (camera == null || _takingPhoto) {
      return;
    }
    setState(() => _takingPhoto = true);
    try {
      if (camera.value.isStreamingImages) {
        await camera.stopImageStream();
      }
      final photo = await camera.takePicture();
      final bytes = await photo.readAsBytes();
      if (mounted) {
        Navigator.of(context).pop(bytes);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _takingPhoto = false);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('La photo a échoué.')));
        await camera.startImageStream(_analyse);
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
                  ? CameraPreview(camera, child: _overlay())
                  : Padding(
                      padding: const EdgeInsets.all(32),
                      child: Text(_error ?? 'Ouverture de la caméra…',
                          textAlign: TextAlign.center, style: const TextStyle(color: softText)),
                    ),
            ),
            Positioned(
              top: 8,
              left: 8,
              right: 8,
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: IconButton.styleFrom(backgroundColor: darkBlue.withValues(alpha: 0.75)),
                    icon: const Icon(Icons.close),
                    tooltip: 'Fermer',
                  ),
                  const SizedBox(width: 8),
                  if (camera != null)
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                            color: darkBlue.withValues(alpha: 0.75), borderRadius: BorderRadius.circular(16)),
                        child: Text(_status(), maxLines: 2, style: const TextStyle(fontSize: 13)),
                      ),
                    ),
                ],
              ),
            ),
            if (camera != null) Positioned(left: 16, right: 16, bottom: 16, child: _controls()),
          ],
        ),
      ),
    );
  }

  Widget? _overlay() {
    final analysis = _last;
    if (analysis == null) {
      return null;
    }
    return LayoutBuilder(
      builder: (context, size) => Stack(children: analysisLayer(analysis, size.maxWidth / analysis.width)),
    );
  }

  Widget _controls() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      decoration: BoxDecoration(color: darkBlue.withValues(alpha: 0.75), borderRadius: BorderRadius.circular(24)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_maxExposure > _minExposure)
            Row(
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
          FilledButton.icon(
            onPressed: _takingPhoto ? null : _takePhoto,
            icon: const Icon(Icons.camera_alt_outlined),
            label: Text(_takingPhoto ? 'Photo…' : 'Prendre la photo'),
          ),
        ],
      ),
    );
  }
}
