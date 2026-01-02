import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../models/video_model.dart';

final videoListProvider =
    StateNotifierProvider<VideoListNotifier, List<VideoModel>>((ref) {
      return VideoListNotifier();
    });

class VideoListNotifier extends StateNotifier<List<VideoModel>> {
  VideoListNotifier() : super([]);

  // Burada Firebase'den veri çekme fonksiyonu olacak
  Future<void> fetchVideos() async {
    // TODO: Firebase'den veri çekilecek
    // Örnek boş veri
    state = [];
  }
}
