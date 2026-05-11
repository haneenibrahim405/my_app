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
        title: ctrl.isRecording
            ? _RecordingIndicator(duration: ctrl.formattedDuration)
            : null,
        centerTitle: true,
      ),
      body: Column(
        children: [
          // ── Top instruction ───────────────────────────────────
          if (!ctrl.isRecording &&
              ctrl.state != CameraState.recording &&
              ctrl.state != CameraState.saving)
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

          // ── Camera Preview ────────────────────────────────────
          Expanded(child: _CameraPreviewArea(ctrl: ctrl)),

          // ── Controls ──────────────────────────────────────────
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

// ── Camera Preview ─────────────────────────────────────────────────

class _CameraPreviewArea extends StatelessWidget {
  final CameraController2 ctrl;
  const _CameraPreviewArea({required this.ctrl});

  @override
  Widget build(BuildContext context) {
    if (ctrl.state == CameraState.done) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_circle, color: AppTheme.primary, size: 72),
            const SizedBox(height: 16),
            const Text('Recording saved to Library',
                style: TextStyle(color: Colors.white70, fontSize: 15)),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pushNamed('/library'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text('View in Library'),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => ctrl.resetToReady(),
              child: const Text('Record another',
                  style: TextStyle(color: Colors.white60)),
            ),
          ],
        ),
      );
    }

    if (ctrl.state == CameraState.error) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, color: Colors.redAccent, size: 56),
              const SizedBox(height: 16),
              Text(
                ctrl.errorMessage ?? 'Camera error',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => ctrl.initialize(),
                style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primary),
                child: const Text('Retry'),
              ),
            ],
          ),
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
            Text('Saving video...',
                style: TextStyle(color: Colors.white70, fontSize: 15)),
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
            : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: CameraPreview(ctrl.controller!),
    );
  }
}

// ── Record Controls ────────────────────────────────────────────────

class _RecordControls extends StatelessWidget {
  final CameraController2 ctrl;
  const _RecordControls({required this.ctrl});

  @override
  Widget build(BuildContext context) {
    if (ctrl.state == CameraState.done ||
        ctrl.state == CameraState.error ||
        ctrl.state == CameraState.uninitialized ||
        ctrl.state == CameraState.initializing) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Play / preview placeholder
          _CircleButton(
            icon: Icons.play_arrow,
            color: Colors.white,
            iconColor: Colors.black87,
            onTap: null,
          ),
          const SizedBox(width: 32),
          // Record / Stop
          _RecordButton(ctrl: ctrl),
          const SizedBox(width: 32),
          // Pause (only during recording)
          _CircleButton(
            icon: Icons.pause,
            color: Colors.white,
            iconColor: Colors.black87,
            onTap: ctrl.isRecording ? () {} : null,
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
    final isRec = ctrl.isRecording;
    return GestureDetector(
      onTap: () {
        if (isRec) {
          ctrl.stopRecording();
        } else {
          ctrl.startRecording();
        }
      },
      child: Container(
        width: 72,
        height: 72,
        decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white),
        child: Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: isRec ? 28 : 52,
            height: isRec ? 28 : 52,
            decoration: BoxDecoration(
              color: AppTheme.recordRed,
              shape: isRec ? BoxShape.rectangle : BoxShape.circle,
              borderRadius: isRec ? BorderRadius.circular(6) : null,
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
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: onTap != null ? color : color.withOpacity(0.5),
        ),
        child: Icon(icon, color: onTap != null ? iconColor : iconColor.withOpacity(0.5)),
      ),
    );
  }
}

// ── Recording duration indicator ──────────────────────────────────

class _RecordingIndicator extends StatelessWidget {
  final String duration;
  const _RecordingIndicator({required this.duration});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.primary,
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
            duration,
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