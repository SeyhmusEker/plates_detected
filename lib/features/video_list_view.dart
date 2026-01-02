import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/video_provider.dart';
import '../models/video_model.dart';

class VideoListView extends ConsumerWidget {
  const VideoListView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final videoList = ref.watch(videoListProvider);
    return ListView.builder(
      itemCount: videoList.length,
      itemBuilder: (context, index) {
        final video = videoList[index];
        return ListTile(
          title: Text(video.title),
          subtitle: Text(video.duration),
        );
      },
    );
  }
}
