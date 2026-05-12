import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../library_controller.dart';
import '../models/video_item.dart';
import '../theme/app_theme.dart';
import '../widgets/app_bottom_nav.dart';
import 'video_player_screen.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  late LibraryController _controller;

  @override
  void initState() {
    super.initState();
    _controller = context.read<LibraryController>();
    _controller.addListener(_refresh);
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller.removeListener(_refresh);
    super.dispose();
  }

  Future<void> _showRenameDialog(VideoItem video) async {
    final confirmed = await showDialog<String>(
      context: context,
      builder: (dialogContext) => _RenameDialog(currentName: video.name),
    );

    if (!mounted) return;

    // confirmed is null (cancelled/dismissed) or the new name string
    if (confirmed != null && confirmed.trim().isNotEmpty) {
      await _controller.renameVideo(video.id, confirmed.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: AppTheme.primary,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Library',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
        actions: [
          if (_controller.videoCount > 0)
            Container(
              margin: const EdgeInsets.only(right: 16),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${_controller.videoCount} Videos',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
        elevation: 0,
      ),
      body: _controller.isLoading
          ? const Center(child: CircularProgressIndicator())
          : _controller.videos.isEmpty
          ? _buildEmpty()
          : ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: _controller.videos.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final video = _controller.videos[index];
                return _VideoTile(
                  video: video,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => VideoPlayerScreen(video: video),
                    ),
                  ),
                  onRename: () => _showRenameDialog(video),
                  onDelete: () => _controller.removeVideo(video.id),
                );
              },
            ),
      bottomNavigationBar: AppBottomNav(
        currentIndex: 3,
        onTap: (i) {
          if (i == 0) Navigator.of(context).pushReplacementNamed('/home');
          if (i == 1) Navigator.of(context).pushReplacementNamed('/upload');
          if (i == 2) Navigator.of(context).pushReplacementNamed('/record');
        },
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.video_library_outlined, size: 64, color: Colors.grey[300]),
          const SizedBox(height: 16),
          Text(
            'No videos yet',
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[500],
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Upload or record a video to get started',
            style: TextStyle(fontSize: 13, color: Colors.grey[400]),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────

class _VideoTile extends StatelessWidget {
  final VideoItem video;
  final VoidCallback onTap;
  final VoidCallback onRename;
  final VoidCallback onDelete;

  const _VideoTile({
    required this.video,
    required this.onTap,
    required this.onRename,
    required this.onDelete,
  });

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);
    if (diff.inMinutes < 60) return '${diff.inMinutes} mins ago';
    if (diff.inHours < 24) return '${diff.inHours} hours ago';
    if (diff.inDays == 1) return 'Yesterday';
    return '${diff.inDays} days ago';
  }

 @override
Widget build(BuildContext context) {
  return Container(
    margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      color: Colors.white, 
      borderRadius: BorderRadius.circular(12),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.05),
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
      ],
    ),
    child: ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      onTap: onTap,

      leading: _Thumbnail(path: video.thumbnailPath),

      title: Text(
        video.name,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),

      subtitle: Text(
        _formatDate(video.createdAt),
        style: TextStyle(fontSize: 12, color: Colors.grey[500]),
      ),

      trailing: PopupMenuButton<String>(
        icon: Icon(Icons.more_vert, color: Colors.grey[500]),
        onSelected: (value) {
          if (value == 'rename') onRename();
          if (value == 'delete') onDelete();
        },
        itemBuilder: (_) => const [
          PopupMenuItem(
            value: 'rename',
            child: ListTile(
              leading: Icon(Icons.drive_file_rename_outline),
              title: Text('Rename'),
              contentPadding: EdgeInsets.zero,
            ),
          ),
          PopupMenuItem(
            value: 'delete',
            child: ListTile(
              leading: Icon(Icons.delete_outline, color: Colors.red),
              title: Text('Delete', style: TextStyle(color: Colors.red)),
              contentPadding: EdgeInsets.zero,
            ),
          ),
        ],
      ),
    ),
  );
}
}

// ─────────────────────────────────────────────────────────────────

class _Thumbnail extends StatelessWidget {
  final String? path;
  const _Thumbnail({this.path});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: 56,
            height: 56,
            child: path != null
                ? Image.file(File(path!), fit: BoxFit.cover)
                : Container(color: Colors.grey[300]),
          ),
          Container(
            width: 56,
            height: 56,
            color: Colors.black26,
            child: const Icon(Icons.play_arrow, color: Colors.white, size: 24),
          ),
        ],
      ),
    );
  }
}
// ─────────────────────────────────────────────────────────────────
// Rename dialog owns its own TextEditingController so it disposes
// it safely when the widget is torn down — never too early.

class _RenameDialog extends StatefulWidget {
  final String currentName;
  const _RenameDialog({required this.currentName});

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final TextEditingController _textController;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(text: widget.currentName);
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  void _submit() {
    Navigator.of(context).pop(_textController.text);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white, // ✅ white dialog

      title: const Text('Rename Video'),

      content: TextField(
        controller: _textController,
        autofocus: true,

        // ✅ cursor color green
        cursorColor: AppTheme.primary,

        decoration: InputDecoration(
          labelText: 'New name',

          // ✅ label text green
          labelStyle: const TextStyle(color: AppTheme.primary),

          // borders green
          border: const OutlineInputBorder(
            borderSide: BorderSide(color: AppTheme.primary),
          ),

          enabledBorder: const OutlineInputBorder(
            borderSide: BorderSide(color: AppTheme.primary),
          ),

          focusedBorder: const OutlineInputBorder(
            borderSide: BorderSide(color: AppTheme.primary, width: 2),
          ),
        ),

        onSubmitted: (_) => _submit(),
      ),

      actionsPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),

      actions: [
        // ✅ Cancel button (white background, green text)
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(null),
          style: OutlinedButton.styleFrom(
            backgroundColor: Colors.white, // box white
            foregroundColor: AppTheme.primary,
            side: const BorderSide(color: AppTheme.primary),
          ),
          child: const Text('Cancel'),
        ),

        // ✅ Rename button (green filled, white text)
        FilledButton(
          onPressed: _submit,
          style: FilledButton.styleFrom(
            backgroundColor: AppTheme.primary,
            foregroundColor: Colors.white,
          ),
          child: const Text('Rename'),
        ),
      ],
    );
  }
}