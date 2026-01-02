import 'package:flutter/material.dart';
import 'package:chewie/chewie.dart';
import 'package:video_player/video_player.dart';
import 'package:firebase_storage/firebase_storage.dart';

class FirebaseVideoPlayer extends StatefulWidget {
  /// Kullanıcı sadece "video2.mp4" girerse, defaultFolder/video2.mp4 yapılır.
  /// Path girerse (ör: "videos/video2.mp4") aynen kullanılır.
  final String fileNameOrPath;

  /// Videoların toplandığı klasör varsa (örn: "videos"), buraya yaz.
  /// Root'taysa null bırak.
  final String? defaultFolder;

  const FirebaseVideoPlayer({
    super.key,
    required this.fileNameOrPath,
    this.defaultFolder,
  });

  @override
  State<FirebaseVideoPlayer> createState() => _FirebaseVideoPlayerState();
}

class _FirebaseVideoPlayerState extends State<FirebaseVideoPlayer> {
  VideoPlayerController? _videoPlayerController;
  ChewieController? _chewieController;

  bool _loading = true;
  String? _error;
  String? _resolvedPath;

  @override
  void initState() {
    super.initState();
    _loadAndInit();
  }

  @override
  void didUpdateWidget(covariant FirebaseVideoPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.fileNameOrPath != widget.fileNameOrPath ||
        oldWidget.defaultFolder != widget.defaultFolder) {
      _disposeControllers();
      _loadAndInit();
    }
  }

  @override
  void dispose() {
    _disposeControllers();
    super.dispose();
  }

  void _disposeControllers() {
    _chewieController?.dispose();
    _chewieController = null;

    _videoPlayerController?.dispose();
    _videoPlayerController = null;
  }

  String _normalizePath(String input, String? defaultFolder) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return trimmed;

    // Path verilmişse direkt kullan
    if (trimmed.contains('/')) return trimmed;

    // Sadece dosya adı ise default folder'a koy
    if (defaultFolder != null && defaultFolder.trim().isNotEmpty) {
      final folder = defaultFolder.trim().replaceAll(RegExp(r'\/+$'), '');
      return '$folder/$trimmed';
    }

    // Root
    return trimmed;
  }

  Future<void> _loadAndInit() async {
    final normalized = _normalizePath(
      widget.fileNameOrPath,
      widget.defaultFolder,
    );

    setState(() {
      _loading = true;
      _error = null;
      _resolvedPath = normalized.isEmpty ? null : normalized;
    });

    if (normalized.isEmpty) {
      setState(() {
        _loading = false;
        _error = 'Dosya adı/path boş olamaz.';
      });
      return;
    }

    try {
      // 1) Storage'dan download URL al
      final ref = FirebaseStorage.instance.ref(normalized);
      final downloadUrl = await ref.getDownloadURL();

      // 2) VideoPlayer init
      final vc = VideoPlayerController.networkUrl(Uri.parse(downloadUrl));
      await vc.initialize();

      // 3) Chewie init
      final cc = ChewieController(
        videoPlayerController: vc,
        autoPlay: false,
        looping: false,
        allowFullScreen: true,
        allowMuting: true,
        showControls: true,
      );

      if (!mounted) return;

      setState(() {
        _videoPlayerController = vc;
        _chewieController = cc;
        _loading = false;
      });
    } on FirebaseException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Firebase Storage hata: ${e.code}\n${e.message ?? ''}';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Video yüklenemedi: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_error != null) {
      return Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Video açılamadı',
              style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red),
            ),
            const SizedBox(height: 8),
            if (_resolvedPath != null)
              Text(
                'Aranan path: $_resolvedPath',
                style: const TextStyle(fontSize: 12),
              ),
            const SizedBox(height: 8),
            Text(_error!, style: const TextStyle(color: Colors.red)),
          ],
        ),
      );
    }

    if (_chewieController != null &&
        _videoPlayerController != null &&
        _videoPlayerController!.value.isInitialized) {
      return AspectRatio(
        aspectRatio: _videoPlayerController!.value.aspectRatio,
        child: Chewie(controller: _chewieController!),
      );
    }

    return const Center(child: Text('Video hazır değil.'));
  }
}
