/// A single body landmark (joint) detected in one video frame.
///
/// x, y are normalized image coordinates, z is relative depth, and
/// visibility is the detector's confidence that the landmark is visible.
class Landmark {
  final double x;
  final double y;
  final double z;
  final double visibility;

  Landmark({
    required this.x,
    required this.y,
    required this.z,
    required this.visibility,
  });

  Map<String, dynamic> toJson() => {
        'x': x,
        'y': y,
        'z': z,
        'visibility': visibility,
      };

  factory Landmark.fromJson(Map<String, dynamic> json) => Landmark(
        x: (json['x'] as num).toDouble(),
        y: (json['y'] as num).toDouble(),
        z: (json['z'] as num).toDouble(),
        visibility: (json['visibility'] as num).toDouble(),
      );
}

/// All landmarks detected at one sampled moment in a video, keyed by
/// landmark name (e.g. "nose", "leftShoulder", "rightKnee").
class KeypointFrame {
  final int frameIndex;
  final int timestampMs;
  final Map<String, Landmark> landmarks;

  KeypointFrame({
    required this.frameIndex,
    required this.timestampMs,
    required this.landmarks,
  });

  Map<String, dynamic> toJson() => {
        'frameIndex': frameIndex,
        'timestampMs': timestampMs,
        'landmarks': landmarks.map((key, value) => MapEntry(key, value.toJson())),
      };

  factory KeypointFrame.fromJson(Map<String, dynamic> json) => KeypointFrame(
        frameIndex: json['frameIndex'] as int,
        timestampMs: json['timestampMs'] as int,
        landmarks: (json['landmarks'] as Map<String, dynamic>).map(
          (key, value) => MapEntry(key, Landmark.fromJson(value as Map<String, dynamic>)),
        ),
      );
}