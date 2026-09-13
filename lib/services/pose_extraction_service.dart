import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';
import 'package:video_thumbnail/video_thumbnail.dart';

import '../models/keypoint_frame.dart';

/// Extracts body keypoints from an already-recorded video file.
///
/// Rather than streaming live camera frames (which conflicts with the
/// existing file-based video recording in CameraController2), this samples
/// still frames out of the saved video at a fixed interval using
/// video_thumbnail, and runs Google's on-device pose model on each one.
/// This is the only file that needs to change if you later swap in a
/// different pose model.
class PoseExtractionService {
  final PoseDetector _poseDetector = PoseDetector(
    options: PoseDetectorOptions(mode: PoseDetectionMode.single),
  );

  /// Samples [videoPath] roughly every [interval] and returns one
  /// [KeypointFrame] per sampled moment where a pose was detected.
  Future<List<KeypointFrame>> extractFromVideo(
    String videoPath, {
    Duration interval = const Duration(milliseconds: 200),
  }) async {
    final duration = await _getVideoDuration(videoPath);
    if (duration == null || duration == Duration.zero) return [];

    final tempDir = await getTemporaryDirectory();
    final frames = <KeypointFrame>[];
    int frameIndex = 0;

    for (int ms = 0; ms < duration.inMilliseconds; ms += interval.inMilliseconds) {
      String? thumbPath;
      try {
        thumbPath = await VideoThumbnail.thumbnailFile(
          video: videoPath,
          thumbnailPath: tempDir.path,
          imageFormat: ImageFormat.JPEG,
          timeMs: ms,
          quality: 80,
        );
        if (thumbPath == null) continue;

        final inputImage = InputImage.fromFilePath(thumbPath);
        final poses = await _poseDetector.processImage(inputImage);

        if (poses.isNotEmpty) {
          final pose = poses.first;
          final landmarks = <String, Landmark>{};
          pose.landmarks.forEach((type, lm) {
            landmarks[type.name] = Landmark(
              x: lm.x,
              y: lm.y,
              z: lm.z,
              visibility: lm.likelihood,
            );
          });

          frames.add(KeypointFrame(
            frameIndex: frameIndex,
            timestampMs: ms,
            landmarks: landmarks,
          ));

          // Print to the terminal so you can see keypoints as they're
          // extracted. Remove or gate this behind a debug flag once
          // you're past the "does this work" stage.
          debugPrint('--- Frame $frameIndex @ ${ms}ms (${landmarks.length} landmarks) ---');
          landmarks.forEach((name, lm) {
            debugPrint(
              '  $name: x=${lm.x.toStringAsFixed(3)} '
              'y=${lm.y.toStringAsFixed(3)} '
              'z=${lm.z.toStringAsFixed(3)} '
              'visibility=${lm.visibility.toStringAsFixed(2)}',
            );
          });
        } else {
          debugPrint('--- Frame $frameIndex @ ${ms}ms: no pose detected ---');
        }
      } catch (_) {
        // Skip a frame that fails to extract/detect rather than
        // aborting the whole session over one bad sample.
      } finally {
        if (thumbPath != null) {
          final f = File(thumbPath);
          if (await f.exists()) await f.delete();
        }
        frameIndex++;
      }
    }

    debugPrint(
      '=== Extraction done: ${frames.length} frames with a detected pose '
      '(video duration ${duration.inMilliseconds}ms) ===',
    );

    return frames;
  }

  Future<Duration?> _getVideoDuration(String videoPath) async {
    final controller = VideoPlayerController.file(File(videoPath));
    try {
      await controller.initialize();
      return controller.value.duration;
    } catch (_) {
      return null;
    } finally {
      await controller.dispose();
    }
  }

  void dispose() {
    _poseDetector.close();
  }
}