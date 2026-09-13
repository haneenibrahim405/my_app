import 'keypoint_frame.dart';

/// Whether this video is the "correct" version of a move (reference) or
/// one the user wants corrected. Only `correction` is wired up for now.
enum VideoPurpose { reference, correction }

/// A full set of extracted keypoints for one video, linked back to its
/// [VideoItem] by id. This is the object sent to the backend — today
/// saved locally, later POSTed as JSON with no shape change needed.
class PoseSession {
  final String id;
  final String videoItemId;
  final VideoPurpose purpose;
  final DateTime recordedAt;
  final List<KeypointFrame> frames;

  PoseSession({
    required this.id,
    required this.videoItemId,
    required this.purpose,
    required this.recordedAt,
    required this.frames,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'videoItemId': videoItemId,
        'purpose': purpose.name,
        'recordedAt': recordedAt.toIso8601String(),
        'frameCount': frames.length,
        'frames': frames.map((f) => f.toJson()).toList(),
      };

  factory PoseSession.fromJson(Map<String, dynamic> json) => PoseSession(
        id: json['id'] as String,
        videoItemId: json['videoItemId'] as String,
        purpose: VideoPurpose.values.byName(json['purpose'] as String),
        recordedAt: DateTime.parse(json['recordedAt'] as String),
        frames: (json['frames'] as List)
            .map((f) => KeypointFrame.fromJson(f as Map<String, dynamic>))
            .toList(),
      );
}