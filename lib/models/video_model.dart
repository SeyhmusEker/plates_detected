class VideoModel {
  final String id;
  final String title;
  final String url;
  final String thumbnail;
  final String duration;
  final String uploadDate;

  VideoModel({
    required this.id,
    required this.title,
    required this.url,
    required this.thumbnail,
    required this.duration,
    required this.uploadDate,
  });

  factory VideoModel.fromMap(Map<String, dynamic> map) {
    return VideoModel(
      id: map['id'] ?? '',
      title: map['title'] ?? '',
      url: map['url'] ?? '',
      thumbnail: map['thumbnail'] ?? '',
      duration: map['duration'] ?? '',
      uploadDate: map['uploadDate'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'url': url,
      'thumbnail': thumbnail,
      'duration': duration,
      'uploadDate': uploadDate,
    };
  }
}
