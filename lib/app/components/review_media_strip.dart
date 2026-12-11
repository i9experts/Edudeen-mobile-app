import 'package:book_store_app/app/data/models/rating/review_model.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:chewie/chewie.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

/// A review's video and photos as small tiles; tap to view full screen.
class ReviewMediaStrip extends StatelessWidget {
  const ReviewMediaStrip({super.key, this.photos = const [], this.video});
  final List<String> photos;
  final ReviewVideo? video;

  Widget _tile(BuildContext context, {required Widget child, required VoidCallback onTap}) => GestureDetector(
        onTap: onTap,
        child: ClipRRect(borderRadius: BorderRadius.circular(14), child: SizedBox(width: 68, height: 68, child: child)),
      );

  @override
  Widget build(BuildContext context) {
    final clip = video;
    if (photos.isEmpty && clip == null) return const SizedBox.shrink();
    final fallback = ColoredBox(color: Luxe.gold.withValues(alpha: .13));
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          if (clip != null)
            _tile(
              context,
              onTap: () => Navigator.of(context).push(MaterialPageRoute(fullscreenDialog: true, builder: (_) => ReviewVideoPage(url: clip.url))),
              child: Stack(fit: StackFit.expand, children: [
                if (clip.posterUrl != null) CachedNetworkImage(imageUrl: clip.posterUrl!, fit: BoxFit.cover, errorWidget: (_, _, _) => fallback) else fallback,
                const Center(child: Icon(Icons.play_circle_fill_rounded, color: Colors.white, size: 30, shadows: [Shadow(blurRadius: 6)])),
              ]),
            ),
          for (final url in photos)
            _tile(
              context,
              onTap: () => showDialog<void>(
                context: context,
                builder: (ctx) => Dialog(
                  backgroundColor: Colors.black,
                  insetPadding: const EdgeInsets.all(12),
                  child: Stack(children: [
                    InteractiveViewer(child: CachedNetworkImage(imageUrl: url, fit: BoxFit.contain)),
                    Positioned(top: 4, right: 4, child: IconButton(onPressed: () => Navigator.of(ctx).pop(), icon: const Icon(Icons.close, color: Colors.white))),
                  ]),
                ),
              ),
              child: CachedNetworkImage(imageUrl: url, fit: BoxFit.cover, errorWidget: (_, _, _) => fallback),
            ),
        ],
      ),
    );
  }
}

class ReviewVideoPage extends StatefulWidget {
  const ReviewVideoPage({super.key, required this.url});
  final String url;

  @override
  State<ReviewVideoPage> createState() => _ReviewVideoPageState();
}

class _ReviewVideoPageState extends State<ReviewVideoPage> {
  late final VideoPlayerController _video = VideoPlayerController.networkUrl(Uri.parse(widget.url));
  ChewieController? _chewie;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _video.initialize().then((_) {
      if (!mounted) return;
      setState(() => _chewie = ChewieController(videoPlayerController: _video, autoPlay: true, aspectRatio: _video.value.aspectRatio));
    }).catchError((_) {
      if (mounted) setState(() => _failed = true);
    });
  }

  @override
  void dispose() {
    _chewie?.dispose();
    _video.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final chewie = _chewie;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(backgroundColor: Colors.black, foregroundColor: Colors.white),
      body: Center(
        child: _failed
            ? const Icon(Icons.videocam_off_outlined, color: Colors.white54, size: 48)
            : chewie == null
                ? const CircularProgressIndicator(color: Luxe.gold)
                : Chewie(controller: chewie),
      ),
    );
  }
}
