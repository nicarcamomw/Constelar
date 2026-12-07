/// A trailer (or gameplay video) on YouTube.
class MediaVideo {
  const MediaVideo({required this.youtubeId, this.name});

  final String youtubeId;

  /// How the source calls it ("Launch Trailer"), if it does.
  final String? name;

  /// YouTube's own still for it (480 × 360, letterboxed to 16:9).
  String get thumbnailUrl => 'https://i.ytimg.com/vi/$youtubeId/hqdefault.jpg';

  /// Opens in the YouTube app when it's there, else in the browser.
  Uri get watchUrl => Uri.parse('https://www.youtube.com/watch?v=$youtubeId');

  static List<MediaVideo> listFromJson(Object? list) => [
    for (final v in (list as List? ?? const []))
      if (v is Map && v['youtubeId'] is String)
        MediaVideo(
          youtubeId: v['youtubeId'] as String,
          name: v['name'] as String?,
        ),
  ];
}
