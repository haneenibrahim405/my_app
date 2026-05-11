// ignore: unused_import
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;

import '../library_controller.dart';
import '../../models/video_item.dart';

enum UploadState { idle, picking, uploading, done, error }

class UploadController extends ChangeNotifier {
  final LibraryController libraryController;
  final ImagePicker _picker = ImagePicker();

  UploadController({required this.libraryController});

  UploadState _state = UploadState.idle;
  String? _selectedPath;
  double _progress = 0;
  String? _errorMessage;
  VideoItem? _lastAdded;

  UploadState get state => _state;
  String? get selectedPath => _selectedPath;
  double get progress => _progress;
  String? get errorMessage => _errorMessage;
  VideoItem? get lastAdded => _lastAdded;
  bool get hasVideo => _selectedPath != null;

  // ── Pick from Gallery ─────────────────────────────────────────
  Future<void> pickFromGallery() async {
    _setState(UploadState.picking);
    try {
      final xfile = await _picker.pickVideo(source: ImageSource.gallery);
      if (xfile == null) {
        _setState(UploadState.idle);
        return;
      }
      _selectedPath = xfile.path;
      _progress = 0;
      _setState(UploadState.idle);
    } catch (e) {
      _errorMessage = 'Could not access gallery: $e';
      _setState(UploadState.error);
    }
  }

  // ── Upload (copy to library) ───────────────────────────────────
  Future<void> uploadVideo() async {
    if (_selectedPath == null) return;
    _setState(UploadState.uploading);
    _progress = 0;
    notifyListeners();

    try {
      // Simulate progress ticks
      for (double t = 0.1; t < 1.0; t += 0.15) {
        await Future.delayed(const Duration(milliseconds: 120));
        _progress = t;
        notifyListeners();
      }

      final name = p.basename(_selectedPath!);
      _lastAdded = await libraryController.addUploadedVideo(
        sourcePath: _selectedPath!,
        name: name,
      );

      _progress = 1.0;
      _setState(UploadState.done);
    } catch (e) {
      _errorMessage = 'Upload failed: $e';
      _setState(UploadState.error);
    }
  }

  void reset() {
    _selectedPath = null;
    _progress = 0;
    _errorMessage = null;
    _lastAdded = null;
    _setState(UploadState.idle);
  }

  void _setState(UploadState s) {
    _state = s;
    notifyListeners();
  }
}