import 'package:camera/camera.dart';

/// نتيجة تحليل إطار كاميرا قادم من طبقة تتبع اليدين (جاهزة لربط MediaPipe مستقبلاً).
class HandGesturePrediction {
  final String label;
  final double confidence;

  const HandGesturePrediction({required this.label, required this.confidence});
}

/// واجهة معيارية لربط محرك تتبع اليدين (مثل MediaPipe Hands) دون تعديل الواجهات.
abstract interface class HandTrackingProvider {
  Future<void> initialize();
  Future<HandGesturePrediction?> processFrame(CameraImage image);
  Future<void> dispose();
}

/// تنفيذ افتراضي خفيف حتى يتم تفعيل نموذج MediaPipe في تحديث قادم.
class NoOpHandTrackingProvider implements HandTrackingProvider {
  const NoOpHandTrackingProvider();

  @override
  Future<void> initialize() async {}

  @override
  Future<HandGesturePrediction?> processFrame(CameraImage image) async => null;

  @override
  Future<void> dispose() async {}
}

/// خدمة إدارة الكاميرا (الاتجاه الثاني: إشارة ← نص وصوت).
class CameraService {
  CameraService({
    HandTrackingProvider? handTracker,
  }) : _handTracker = handTracker ?? const NoOpHandTrackingProvider();

  final HandTrackingProvider _handTracker;

  List<CameraDescription> _cameras = const [];
  CameraController? _controller;
  int _selectedCameraIndex = 0;
  bool _isStreaming = false;
  String? _errorMessage;

  CameraController? get controller => _controller;
  bool get isInitialized => _controller?.value.isInitialized ?? false;
  bool get canSwitchCamera => _cameras.length > 1;
  String? get errorMessage => _errorMessage;

  Future<bool> initialize({bool preferFront = true}) async {
    _errorMessage = null;
    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        _errorMessage = 'لا توجد كاميرا متاحة على هذا الجهاز.';
        return false;
      }

      if (preferFront) {
        final frontIdx = _cameras.indexWhere(
          (c) => c.lensDirection == CameraLensDirection.front,
        );
        _selectedCameraIndex = frontIdx >= 0 ? frontIdx : 0;
      } else {
        _selectedCameraIndex = 0;
      }

      await _handTracker.initialize();
      return await _openSelectedCamera();
    } catch (_) {
      _errorMessage = 'تعذر تشغيل الكاميرا الآن. تأكد من منح الإذن المطلوب.';
      return false;
    }
  }

  Future<bool> switchCamera() async {
    if (_cameras.length < 2) return false;
    _selectedCameraIndex = (_selectedCameraIndex + 1) % _cameras.length;
    return _openSelectedCamera();
  }

  Future<bool> _openSelectedCamera() async {
    await stopImageStream();
    final oldController = _controller;
    _controller = null;
    await oldController?.dispose();

    try {
      final newController = CameraController(
        _cameras[_selectedCameraIndex],
        ResolutionPreset.medium,
        enableAudio: false,
      );
      await newController.initialize();
      _controller = newController;
      _errorMessage = null;
      return true;
    } catch (_) {
      _errorMessage = 'تعذر فتح الكاميرا المحددة على هذا الجهاز.';
      return false;
    }
  }

  /// تفعيل بث الإطارات عند توصيل محرك MediaPipe مستقبلاً.
  Future<void> startHandTrackingStream({
    required void Function(HandGesturePrediction prediction) onPrediction,
  }) async {
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized || _isStreaming) return;

    _isStreaming = true;
    await ctrl.startImageStream((CameraImage image) async {
      final result = await _handTracker.processFrame(image);
      if (result != null && result.confidence >= 0.65) {
        onPrediction(result);
      }
    });
  }

  Future<void> stopImageStream() async {
    final ctrl = _controller;
    if (ctrl != null && _isStreaming && ctrl.value.isStreamingImages) {
      try {
        await ctrl.stopImageStream();
      } catch (_) {}
    }
    _isStreaming = false;
  }

  Future<void> dispose() async {
    await stopImageStream();
    await _controller?.dispose();
    _controller = null;
    await _handTracker.dispose();
  }
}
