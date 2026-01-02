import 'package:chewie/chewie.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

class HomePage extends StatefulWidget {
  /// Örn: "video2.mp4" veya "videos/video2.mp4"
  final String initialInput;

  /// Eğer kullanıcı sadece "video2.mp4" girerse, bunu varsayılan klasöre bağlarız.
  /// Örn: defaultFolder: "videos"
  final String? defaultFolder;

  const HomePage({
    super.key,
    this.initialInput = 'video2.mp4',
    this.defaultFolder,
  });

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final TextEditingController _textController;

  VideoPlayerController? _videoController;
  ChewieController? _chewieController;

  bool _loading = false;
  String? _error;
  String? _currentResolvedPath;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(text: widget.initialInput);

    // ilk açılışta otomatik yüklemek istersen:
    _loadAndPlay(_textController.text);
  }

  @override
  void dispose() {
    _disposePlayers();
    _textController.dispose();
    super.dispose();
  }

  void _disposePlayers() {
    _chewieController?.dispose();
    _chewieController = null;

    _videoController?.dispose();
    _videoController = null;
  }

  String _normalizePath(String input, String? defaultFolder) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return trimmed;

    // Kullanıcı path yazdıysa (içinde / varsa) direkt kabul
    if (trimmed.contains('/')) return trimmed;

    // Sadece dosya adı girdiyse: defaultFolder/video.mp4
    if (defaultFolder != null && defaultFolder.trim().isNotEmpty) {
      final folder = defaultFolder.trim().replaceAll(RegExp(r'\/+$'), '');
      return '$folder/$trimmed';
    }

    // Default folder yoksa root'ta arar
    return trimmed;
  }

  Future<void> _loadAndPlay(String input) async {
    final normalizedPath = _normalizePath(input, widget.defaultFolder);

    if (normalizedPath.isEmpty) {
      setState(() {
        _error = 'Dosya adı / path boş olamaz.';
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
      _currentResolvedPath = normalizedPath;
    });

    try {
      // Öncekileri kapat
      _disposePlayers();

      // Storage'dan download url al
      final ref = FirebaseStorage.instance.ref(normalizedPath);
      final url = await ref.getDownloadURL();

      // Video controller
      final vc = VideoPlayerController.networkUrl(Uri.parse(url));
      await vc.initialize();

      // Chewie controller
      final cc = ChewieController(
        videoPlayerController: vc,
        autoPlay: true,
        looping: false,
        allowFullScreen: true,
        allowMuting: true,
        showControls: true,
        materialProgressColors: ChewieProgressColors(
          playedColor: Colors.red,
          handleColor: Colors.redAccent,
          bufferedColor: Colors.white24,
          backgroundColor: Colors.white12,
        ),
      );

      if (!mounted) return;
      setState(() {
        _videoController = vc;
        _chewieController = cc;
        _loading = false;
      });
    } on FirebaseException catch (e) {
      // Yaygın: object-not-found, unauthorized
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
    final resolved = _currentResolvedPath;

    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Firebase Storage MP4 Oynatıcı (Chewie)',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),

            TextField(
              controller: _textController,
              decoration: InputDecoration(
                labelText: 'MP4 dosya adı veya path',
                hintText: widget.defaultFolder != null
                    ? 'Örn: video2.mp4 veya ${widget.defaultFolder}/video2.mp4'
                    : 'Örn: video2.mp4 veya videos/video2.mp4',
                border: const OutlineInputBorder(),
              ),
              onSubmitted: _loadAndPlay,
            ),
            const SizedBox(height: 10),

            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _loading
                        ? null
                        : () => _loadAndPlay(_textController.text),
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('Yükle & Oynat'),
                  ),
                ),
                const SizedBox(width: 10),
                IconButton(
                  tooltip: 'Durdur / Temizle',
                  onPressed: _loading
                      ? null
                      : () {
                          setState(() {
                            _error = null;
                            _currentResolvedPath = null;
                          });
                          _disposePlayers();
                        },
                  icon: const Icon(Icons.stop_circle_outlined),
                ),
              ],
            ),

            if (resolved != null) ...[
              const SizedBox(height: 8),
              Text(
                'Aranan path: $resolved',
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],

            const SizedBox(height: 12),

            if (_loading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (_error != null)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(_error!, style: const TextStyle(color: Colors.red)),
              )
            else if (_chewieController != null)
              AspectRatio(
                aspectRatio: _videoController!.value.aspectRatio,
                child: Chewie(controller: _chewieController!),
              )
            else
              const Text('Bir dosya adı/path girip “Yükle & Oynat”a bas.'),
          ],
        ),
      ),
    );
  }
}
