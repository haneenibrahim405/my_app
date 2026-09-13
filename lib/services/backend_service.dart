import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../models/pose_session.dart';

/// Shape of a "send keypoints" result — deliberately mirrors what a real
/// API response would look like (success flag, message, echoed id, count)
/// so only [BackendService] needs to change once the real backend exists.
class BackendResponse {
  final bool success;
  final String message;
  final String sessionId;
  final int framesReceived;

  BackendResponse({
    required this.success,
    required this.message,
    required this.sessionId,
    required this.framesReceived,
  });
}

/// Stands in for the real backend. Today it writes the session to local
/// device storage as JSON. Later, replace the body of [sendPoseSession]
/// with an actual HTTP POST — the signature and [BackendResponse] shape
/// can stay exactly the same everywhere it's called.
class BackendService {
  Future<Directory> _sessionsDir() async {
    final dir = await getApplicationDocumentsDirectory();
    final sessionsDir = Directory('${dir.path}/phyprog_pose_sessions');
    if (!await sessionsDir.exists()) {
      await sessionsDir.create(recursive: true);
    }
    return sessionsDir;
  }

  Future<BackendResponse> sendPoseSession(PoseSession session) async {
    try {
      final sessionsDir = await _sessionsDir();
      final file = File('${sessionsDir.path}/${session.id}.json');
      final jsonString = jsonEncode(session.toJson());
      await file.writeAsString(jsonString);

      debugPrint('=== Keypoints saved to: ${file.path} ===');
      debugPrint('=== File content (${jsonString.length} chars): ===');
      debugPrint(jsonString);

      // Simulate network latency so the UI behaves the same way it will
      // once this is a real HTTP call.
      await Future.delayed(const Duration(milliseconds: 300));

      return BackendResponse(
        success: true,
        message: 'Keypoints received successfully',
        sessionId: session.id,
        framesReceived: session.frames.length,
      );
    } catch (e) {
      return BackendResponse(
        success: false,
        message: 'Failed to save keypoints: $e',
        sessionId: session.id,
        framesReceived: 0,
      );
    }
  }

  /// Handy later for a "keypoints saved" indicator in the library screen.
  Future<List<PoseSession>> getAllSessions() async {
    final sessionsDir = await _sessionsDir();
    final sessions = <PoseSession>[];

    for (final entity in sessionsDir.listSync()) {
      if (entity is File && entity.path.endsWith('.json')) {
        final content = await entity.readAsString();
        sessions.add(PoseSession.fromJson(jsonDecode(content)));
      }
    }
    return sessions;
  }
}