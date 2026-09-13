import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/camera_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/app_bottom_nav.dart';

class RecordScreen extends StatefulWidget {
  const RecordScreen({super.key});

  @override
  State<RecordScreen> createState() => _RecordScreenState();
}

class _RecordScreenState extends State<RecordScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CameraController2>().initialize();
    });
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<CameraController2>();

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: (ctrl.isRecording || ctrl.isPaused)
            ? _RecordingIndicator(
                duration: ctrl.formattedDuration,
                isPaused: ctrl.isPaused,
              )
            : null,
        centerTitle: true,
      ),
      body: Column(
        children: [
          if (!ctrl.isRecording &&
              !ctrl.isPaused &&
              ctrl.state != CameraState.saving &&
              ctrl.state != CameraState.analyzing)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                ctrl.state == CameraState.done
                    ? 'Video saved!'
                    : 'Record your video\nfor analysis',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),

          Expanded(child: _CameraPreviewArea(ctrl: ctrl)),

          _RecordControls(ctrl: ctrl),
          const SizedBox(height: 16),
        ],
      ),
      bottomNavigationBar: AppBottomNav(
        currentIndex: 2,
        onTap: (i) {
          if (i == 0) Navigator.of(context).pushReplacementNamed('/home');
          if (i == 1) Navigator.of(context).pushReplacementNamed('/upload');
          if (i == 3) Navigator.of(context).pushReplacementNamed('/library');
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// CAMERA PREVIEW
// ─────────────────────────────────────────────────────────────

class _CameraPreviewArea extends StatelessWidget {
  final CameraController2 ctrl;
  const _CameraPreviewArea({required this.ctrl});

  @override
  Widget build(BuildContext context) {
    if (ctrl.state == CameraState.done) {
      final response = ctrl.lastBackendResponse;
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_circle,
                color: AppTheme.primary, size: 72),
            const SizedBox(height: 16),
            const Text(
              'Recording saved to Library',
              style: TextStyle(color: Colors.white70, fontSize: 15),
            ),
            if (response != null) ...[
              const SizedBox(height: 8),
              Text(
                response.success
                    ? '${response.message} · ${response.framesReceived} keypoint frames'
                    : response.message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: response.success ? AppTheme.primary : Colors.redAccent,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 24),

            ElevatedButton(
              onPressed: () =>
                  Navigator.of(context).pushNamed('/library'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text('View in Library'),
            ),

            const SizedBox(height: 12),

            TextButton(
              onPressed: () => ctrl.resetToReady(),
              child: const Text(
                'Record another',
                style: TextStyle(color: Colors.white60),
              ),
            ),
          ],
        ),
      );
    }

    if (ctrl.state == CameraState.error) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline,
                color: Colors.redAccent, size: 56),
            const SizedBox(height: 16),
            Text(
              ctrl.errorMessage ?? 'Camera error',
              style: const TextStyle(color: Colors.white70),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => ctrl.initialize(),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primary,
              ),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (ctrl.state == CameraState.uninitialized ||
        ctrl.state == CameraState.initializing) {
      return const Center(
        child: CircularProgressIndicator(color: AppTheme.primary),
      );
    }

    if (ctrl.state == CameraState.saving) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: AppTheme.primary),
            SizedBox(height: 16),
            Text(
              'Saving video...',
              style: TextStyle(color: Colors.white70),
            ),
          ],
        ),
      );
    }

    if (ctrl.state == CameraState.analyzing) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: AppTheme.primary),
            SizedBox(height: 16),
            Text(
              'Extracting keypoints...',
              style: TextStyle(color: Colors.white70),
            ),
          ],
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: ctrl.isRecording
            ? Border.all(color: AppTheme.recordRed, width: 2)
            : ctrl.isPaused
                ? Border.all(color: Colors.orange, width: 2)
                : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: CameraPreview(ctrl.controller!),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// CONTROLS (UPDATED - removed left button)
// ─────────────────────────────────────────────────────────────

class _RecordControls extends StatelessWidget {
  final CameraController2 ctrl;
  const _RecordControls({required this.ctrl});

  @override
  Widget build(BuildContext context) {
    if (ctrl.state == CameraState.done ||
        ctrl.state == CameraState.error ||
        ctrl.state == CameraState.uninitialized ||
        ctrl.state == CameraState.initializing ||
        ctrl.state == CameraState.analyzing) {
      return const SizedBox.shrink();
    }

    final bool canPause = ctrl.isRecording || ctrl.isPaused;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // فقط زرار التسجيل
          _RecordButton(ctrl: ctrl),

          const SizedBox(width: 32),

          // زرار pause / resume
          _CircleButton(
            icon: ctrl.isPaused ? Icons.play_arrow : Icons.pause,
            color: Colors.white,
            iconColor: Colors.black87,
            onTap: canPause
                ? () {
                    if (ctrl.isPaused) {
                      ctrl.resumeRecording();
                    } else {
                      ctrl.pauseRecording();
                    }
                  }
                : null,
          ),
        ],
      ),
    );
  }
}

class _RecordButton extends StatelessWidget {
  final CameraController2 ctrl;
  const _RecordButton({required this.ctrl});

  @override
  Widget build(BuildContext context) {
    final bool active = ctrl.isRecording || ctrl.isPaused;

    return GestureDetector(
      onTap: () async {
        if (active) {
          await ctrl.stopRecording();
          if (!context.mounted) return;
          final response = ctrl.lastBackendResponse;
          if (response != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  response.success
                      ? '${response.message} (${response.framesReceived} keypoint frames)'
                      : response.message,
                ),
                backgroundColor: response.success ? AppTheme.primary : Colors.red,
              ),
            );
          }
        } else {
          ctrl.startRecording();
        }
      },
      child: Container(
        width: 72,
        height: 72,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white,
        ),
        child: Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: active ? 28 : 52,
            height: active ? 28 : 52,
            decoration: BoxDecoration(
              color: AppTheme.recordRed,
              shape: active ? BoxShape.rectangle : BoxShape.circle,
              borderRadius: active ? BorderRadius.circular(6) : null,
            ),
          ),
        ),
      ),
    );
  }
}

class _CircleButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color iconColor;
  final VoidCallback? onTap;

  const _CircleButton({
    required this.icon,
    required this.color,
    required this.iconColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bool enabled = onTap != null;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: enabled ? color : color.withOpacity(0.5),
        ),
        child: Icon(
          icon,
          color: enabled ? iconColor : iconColor.withOpacity(0.5),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// TIMER
// ─────────────────────────────────────────────────────────────

class _RecordingIndicator extends StatelessWidget {
  final String duration;
  final bool isPaused;

  const _RecordingIndicator({
    required this.duration,
    required this.isPaused,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: isPaused ? Colors.orange : AppTheme.primary,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            isPaused ? 'PAUSED  $duration' : duration,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}