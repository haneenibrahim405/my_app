import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:uuid/uuid.dart';

import '../library_controller.dart';
import '../../models/video_item.dart';
import '../../models/pose_session.dart';
import '../../services/pose_extraction_service.dart';
import '../../services/backend_service.dart';

enum CameraState {
  uninitialized,
  initializing,
  ready,
  recording,
  paused,
  saving,
  analyzing,
  done,
  error,
}

class CameraController2 extends ChangeNotifier {
  final LibraryController libraryController;
  static const _uuid = Uuid();

  CameraController2({required this.libraryController});

  CameraController? _controller;
  CameraState _state = CameraState.uninitialized;
  String? _errorMessage;
  List<CameraDescription> _cameras = [];
  int _selectedCameraIndex = 0;
  VideoItem? _lastRecorded;
  Duration _recordDuration = Duration.zero;
  Timer? _durationTimer;

  final PoseExtractionService _poseService = PoseExtractionService();
  final BackendService _backendService = BackendService();
  BackendResponse? _lastBackendResponse;

  CameraController? get controller => _controller;
  CameraState get state => _state;
  String? get errorMessage => _errorMessage;
  bool get isInitialized => _controller?.value.isInitialized ?? false;
  bool get isRecording => _state == CameraState.recording;
  bool get isPaused => _state == CameraState.paused;        
  VideoItem? get lastRecorded => _lastRecorded;
  Duration get recordDuration => _recordDuration;
  BackendResponse? get lastBackendResponse => _lastBackendResponse;

  // ── Permissions & Init ────────────────────────────────────────
  Future<bool> requestPermissions() async {
    final camera = await Permission.camera.request();
    final mic = await Permission.microphone.request();
    return camera.isGranted && mic.isGranted;
  }

  Future<void> initialize() async {
    _setState(CameraState.initializing);
    try {
      final granted = await requestPermissions();
      if (!granted) {
        _errorMessage = 'Camera and microphone permissions are required.';
        _setState(CameraState.error);
        return;
      }
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        _errorMessage = 'No cameras found on this device.';
        _setState(CameraState.error);
        return;
      }
      await _initCamera(_selectedCameraIndex);
    } catch (e) {
      _errorMessage = 'Failed to initialize camera: $e';
      _setState(CameraState.error);
    }
  }

  Future<void> _initCamera(int index) async {
    await _controller?.dispose();
    _controller = CameraController(
      _cameras[index],
      ResolutionPreset.high,
      enableAudio: true,
    );
    await _controller!.initialize();
    _setState(CameraState.ready);
  }

  Future<void> switchCamera() async {
    if (_cameras.length < 2) return;
    _selectedCameraIndex = (_selectedCameraIndex + 1) % _cameras.length;
    _setState(CameraState.initializing);
    await _initCamera(_selectedCameraIndex);
  }

  // ── Recording ─────────────────────────────────────────────────
  Future<void> startRecording() async {
    if (_state != CameraState.ready) return;
    try {
      await _controller!.startVideoRecording();
      _recordDuration = Duration.zero;
      _durationTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        _recordDuration += const Duration(seconds: 1);
        notifyListeners();
      });
      _setState(CameraState.recording);
    } catch (e) {
      _errorMessage = 'Could not start recording: $e';
      _setState(CameraState.error);
    }
  }

  
  Future<void> pauseRecording() async {
    if (_state != CameraState.recording) return;
    try {
      await _controller!.pauseVideoRecording();
      _durationTimer?.cancel();          // stop the timer while paused
      _setState(CameraState.paused);
    } catch (e) {
      _errorMessage = 'Could not pause recording: $e';
      _setState(CameraState.error);
    }
  }


  Future<void> resumeRecording() async {
    if (_state != CameraState.paused) return;
    try {
      await _controller!.resumeVideoRecording();
      // restart the timer from where it left off
      _durationTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        _recordDuration += const Duration(seconds: 1);
        notifyListeners();
      });
      _setState(CameraState.recording);
    } catch (e) {
      _errorMessage = 'Could not resume recording: $e';
      _setState(CameraState.error);
    }
  }

  Future<VideoItem?> stopRecording() async {
   
    if (_state != CameraState.recording && _state != CameraState.paused) {
      return null;
    }
    _durationTimer?.cancel();
    _setState(CameraState.saving);
    try {
      final xfile = await _controller!.stopVideoRecording();
      final dir = await getApplicationDocumentsDirectory();
      final videosDir = Directory('${dir.path}/phyprog_videos');
      if (!await videosDir.exists()) await videosDir.create(recursive: true);
      final fileName = 'recorded_${_uuid.v4()}.mp4';
      final dest = '${videosDir.path}/$fileName';
      await File(xfile.path).copy(dest);

      _lastRecorded = await libraryController.addRecordedVideo(
        sourcePath: dest,
        name: fileName,
      );

      // Video is saved — now extract keypoints and send them off.
      _setState(CameraState.analyzing);
      try {
        final frames = await _poseService.extractFromVideo(dest);
        final session = PoseSession(
          id: _uuid.v4(),
          videoItemId: _lastRecorded!.id,
          purpose: VideoPurpose.correction,
          recordedAt: DateTime.now(),
          frames: frames,
        );
        _lastBackendResponse = await _backendService.sendPoseSession(session);
      } catch (e) {
        _lastBackendResponse = BackendResponse(
          success: false,
          message: 'Keypoint extraction failed: $e',
          sessionId: '',
          framesReceived: 0,
        );
      }

      _setState(CameraState.done);
      return _lastRecorded;
    } catch (e) {
      _errorMessage = 'Could not save recording: $e';
      _setState(CameraState.error);
      return null;
    }
  }

  void resetToReady() {
    _lastRecorded = null;
    _lastBackendResponse = null;
    _recordDuration = Duration.zero;
    _setState(CameraState.ready);
  }

  // ── Dispose ───────────────────────────────────────────────────
  @override
  void dispose() {
    _durationTimer?.cancel();
    _controller?.dispose();
    _poseService.dispose();
    super.dispose();
  }

  void _setState(CameraState s) {
    _state = s;
    notifyListeners();
  }

  String get formattedDuration {
    final m = _recordDuration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = _recordDuration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }
}