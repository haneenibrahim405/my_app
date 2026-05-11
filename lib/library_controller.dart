import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import 'package:video_thumbnail/video_thumbnail.dart';
import '../models/video_item.dart';

class LibraryController extends ChangeNotifier {
  static const _storageKey = 'phyprog_videos';
  static const _uuid = Uuid();

  List<VideoItem> _videos = [];
  bool _isLoading = false;

  List<VideoItem> get videos => List.unmodifiable(_videos);
  bool get isLoading => _isLoading;
  int get videoCount => _videos.length;

  // ── Lifecycle ─────────────────────────────────────────────────
  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();
    await _loadFromStorage();
    _isLoading = false;
    notifyListeners();
  }

  // ── Add Videos ────────────────────────────────────────────────
  Future<VideoItem> addUploadedVideo({
    required String sourcePath,
    required String name,
  }) async {
    final destPath = await _copyVideoToAppDir(sourcePath, name);
    final thumbPath = await _generateThumbnail(destPath);
    final item = VideoItem(
      id: _uuid.v4(),
      path: destPath,
      name: name,
      createdAt: DateTime.now(),
      source: VideoSource.uploaded,
      thumbnailPath: thumbPath,
    );
    _videos.insert(0, item);
    await _saveToStorage();
    notifyListeners();
    return item;
  }

  Future<VideoItem> addRecordedVideo({
    required String sourcePath,
    required String name,
  }) async {
    final destPath = await _copyVideoToAppDir(sourcePath, name);
    final thumbPath = await _generateThumbnail(destPath);
    final item = VideoItem(
      id: _uuid.v4(),
      path: destPath,
      name: name,
      createdAt: DateTime.now(),
      source: VideoSource.recorded,
      thumbnailPath: thumbPath,
    );
    _videos.insert(0, item);
    await _saveToStorage();
    notifyListeners();
    return item;
  }

  // ── Rename Video ──────────────────────────────────────────────
  Future<void> renameVideo(String id, String newName) async {
    final trimmed = newName.trim();
    if (trimmed.isEmpty) return;
    final index = _videos.indexWhere((v) => v.id == id);
    if (index == -1) return;
    _videos[index] = _videos[index].copyWith(name: trimmed);
    await _saveToStorage();
    notifyListeners();
  }

  // ── Remove Video ──────────────────────────────────────────────
  Future<void> removeVideo(String id) async {
    final item = _videos.firstWhere((v) => v.id == id);
    try {
      final file = File(item.path);
      if (await file.exists()) await file.delete();
      if (item.thumbnailPath != null) {
        final thumb = File(item.thumbnailPath!);
        if (await thumb.exists()) await thumb.delete();
      }
    } catch (_) {}
    _videos.removeWhere((v) => v.id == id);
    await _saveToStorage();
    notifyListeners();
  }

  // ── Private Helpers ───────────────────────────────────────────
  Future<String> _copyVideoToAppDir(String sourcePath, String name) async {
    final dir = await getApplicationDocumentsDirectory();
    final videosDir = Directory('${dir.path}/phyprog_videos');
    if (!await videosDir.exists()) await videosDir.create(recursive: true);
    final ext = sourcePath.contains('.') ? sourcePath.split('.').last : 'mp4';
    final fileName = '${_uuid.v4()}.$ext';
    final dest = '${videosDir.path}/$fileName';
    await File(sourcePath).copy(dest);
    return dest;
  }

  /// Returns the thumbnail file path, or null on failure.
  Future<String?> _generateThumbnail(String videoPath) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final thumbDir = Directory('${dir.path}/phyprog_thumbs');
      if (!await thumbDir.exists()) await thumbDir.create(recursive: true);

      final thumbPath = await VideoThumbnail.thumbnailFile(
        video: videoPath,
        thumbnailPath: thumbDir.path,
        imageFormat: ImageFormat.JPEG,
        maxWidth: 200,
        quality: 75,
      );
      return thumbPath;
    } catch (e) {
      debugPrint('Thumbnail generation failed: $e');
      return null;
    }
  }

  Future<void> _loadFromStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw == null) return;
      final List<dynamic> jsonList = jsonDecode(raw);
      _videos = jsonList
          .map((e) => VideoItem.fromJson(e as Map<String, dynamic>))
          .where((v) => File(v.path).existsSync())
          .toList();
    } catch (e) {
      debugPrint('LibraryController load error: $e');
    }
  }

  Future<void> _saveToStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = jsonEncode(_videos.map((v) => v.toJson()).toList());
      await prefs.setString(_storageKey, raw);
    } catch (e) {
      debugPrint('LibraryController save error: $e');
    }
  }
}