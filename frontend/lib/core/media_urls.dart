/// Every uploaded video has a JPG poster frame at the same path with a
/// `.jpg` extension - the app uploads one alongside each R2 video, and
/// Cloudinary auto-generates one for older posts. Lets feed cards show a
/// lightweight thumbnail instead of loading a video player per card; if it's
/// missing (e.g. a web upload) callers fall back to a placeholder.
String videoThumbnailUrl(String videoUrl) {
  final lastDot = videoUrl.lastIndexOf('.');
  if (lastDot == -1) return videoUrl;
  return '${videoUrl.substring(0, lastDot)}.jpg';
}
