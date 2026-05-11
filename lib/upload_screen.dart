import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';

import '../controllers/upload_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/app_bottom_nav.dart';
import '../widgets/primary_button.dart';

class UploadScreen extends StatefulWidget {
  const UploadScreen({super.key});

  @override
  State<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends State<UploadScreen> {
  VideoPlayerController? _videoController;

  @override
  void dispose() {
    _videoController?.dispose();
    super.dispose();
  }

  Future<void> _initVideoPreview(String path) async {
    await _videoController?.dispose();
    _videoController = VideoPlayerController.file(File(path));
    await _videoController!.initialize();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<UploadController>();

    // Init preview when a video is selected
    if (ctrl.hasVideo &&
        _videoController == null &&
        ctrl.selectedPath != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _initVideoPreview(ctrl.selectedPath!);
      });
    }

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        leading: const BackButton(),
        backgroundColor: AppTheme.background,
        elevation: 0,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 8),
              Text(
                ctrl.state == UploadState.done
                    ? 'Use a Video for\nPerformance Analysis'
                    : 'Upload your video\nfor analysis',
                textAlign: TextAlign.center,
                style: AppTheme.heading1.copyWith(fontSize: 20),
              ),
              const SizedBox(height: 32),
              // ── Video Preview / Picker Area ───────────────────
              Expanded(
                child: _VideoPickerArea(
                  controller: ctrl,
                  videoPlayerCtrl: _videoController,
                  onPickTap: () async {
                    await ctrl.pickFromGallery();
                    if (ctrl.selectedPath != null) {
                      await _initVideoPreview(ctrl.selectedPath!);
                    }
                  },
                ),
              ),
              const SizedBox(height: 24),
              // ── Progress Bar ──────────────────────────────────
              if (ctrl.state == UploadState.uploading ||
                  ctrl.state == UploadState.done)
                _ProgressSection(progress: ctrl.progress),
              const SizedBox(height: 16),
              // ── Action Button ─────────────────────────────────
              _UploadActionButton(ctrl: ctrl),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
      bottomNavigationBar: AppBottomNav(
        currentIndex: 1,
        onTap: (i) {
          if (i == 0) Navigator.of(context).pushReplacementNamed('/home');
          if (i == 2) Navigator.of(context).pushReplacementNamed('/record');
          if (i == 3) Navigator.of(context).pushReplacementNamed('/library');
        },
      ),
    );
  }
}

// ── Sub-widgets ───────────────────────────────────────────────────

class _VideoPickerArea extends StatelessWidget {
  final UploadController controller;
  final VideoPlayerController? videoPlayerCtrl;
  final VoidCallback onPickTap;

  const _VideoPickerArea({
    required this.controller,
    required this.videoPlayerCtrl,
    required this.onPickTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasVideo = controller.hasVideo;
    final isReady = videoPlayerCtrl?.value.isInitialized ?? false;
    final isDone = controller.state == UploadState.done;

    return GestureDetector(
      onTap: (!hasVideo || isDone) ? onPickTap : null,
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.black,
          borderRadius: BorderRadius.circular(14),
        ),
        clipBehavior: Clip.antiAlias,
        child: hasVideo && isReady
            ? Stack(
                alignment: Alignment.center,
                children: [
                  AspectRatio(
                    aspectRatio: videoPlayerCtrl!.value.aspectRatio,
                    child: VideoPlayer(videoPlayerCtrl!),
                  ),
                  if (isDone)
                    Container(
                      color: Colors.black38,
                      child: const Icon(Icons.check_circle,
                          color: Colors.white, size: 56),
                    ),
                ],
              )
            : Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.image_outlined,
                        color: Colors.white54, size: 40),
                    const SizedBox(height: 12),
                    const Text(
                      'Import from gallery',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _ProgressSection extends StatelessWidget {
  final double progress;
  const _ProgressSection({required this.progress});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress,
                  backgroundColor: AppTheme.divider,
                  valueColor:
                      const AlwaysStoppedAnimation<Color>(AppTheme.primary),
                  minHeight: 6,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              '${(progress * 100).toInt()}%',
              style: const TextStyle(
                color: AppTheme.primary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        if (progress >= 1.0) ...[
          const SizedBox(height: 6),
          Row(
            children: const [
              Icon(Icons.check_circle, color: AppTheme.primary, size: 16),
              SizedBox(width: 6),
              Text(
                'Upload complete',
                style: TextStyle(
                  color: AppTheme.primary,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 12),
      ],
    );
  }
}

class _UploadActionButton extends StatelessWidget {
  final UploadController ctrl;
  const _UploadActionButton({required this.ctrl});

  @override
  Widget build(BuildContext context) {
    if (ctrl.state == UploadState.done) {
      return Column(
        children: [
          PrimaryButton(
            label: 'Go to Library',
            onPressed: () {
              ctrl.reset();
              Navigator.of(context).pushNamed('/library');
            },
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () => ctrl.reset(),
            child: const Text(
              'Upload another',
              style: TextStyle(color: AppTheme.primary),
            ),
          ),
        ],
      );
    }

    return PrimaryButton(
      label: 'Upload',
      isLoading: ctrl.state == UploadState.uploading ||
          ctrl.state == UploadState.picking,
      onPressed: ctrl.hasVideo ? ctrl.uploadVideo : ctrl.pickFromGallery,
    );
  }
}