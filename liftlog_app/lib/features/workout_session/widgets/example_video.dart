import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../exercises/models/exercise.dart';
import '../../exercises/widgets/exercise_video.dart' show kYoutubeOrigin;

class ExampleVideo extends StatefulWidget {
  const ExampleVideo({
    super.key,
    required this.exercise,
    this.autoStart = false,
    this.badge,
  });

  final Exercise exercise;
  final bool autoStart;
  final String? badge;

  @override
  State<ExampleVideo> createState() => _ExampleVideoState();
}

class _ExampleVideoState extends State<ExampleVideo> {
  YoutubePlayerController? _player;

  @override
  void initState() {
    super.initState();
    if (widget.autoStart) _create();
  }

  void _create() {
    final id = widget.exercise.youtubeId;
    if (id == null) return;
    _player = YoutubePlayerController.fromVideoId(
      videoId: id,
      autoPlay: true,
      params: YoutubePlayerParams(
        mute: true,
        loop: true,
        showControls: false,
        showFullscreenButton: false,
        origin: kYoutubeOrigin,
      ),
    );
  }

  @override
  void dispose() {
    _player?.close();
    super.dispose();
  }

  Widget _thumb() {
    final url = widget.exercise.thumbnailUrl(hq: true);
    return GestureDetector(
      onTap: widget.exercise.youtubeId == null ? null : () => setState(_create),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (url != null)
            Image.network(url, fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(color: AppColors.surfaceHigh))
          else
            Container(color: AppColors.surfaceHigh),
          Container(color: Colors.black.withValues(alpha: 0.25)),
          if (widget.exercise.youtubeId != null)
            Center(
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                    color: AppColors.lime, borderRadius: BorderRadius.circular(28)),
                child: const Icon(Icons.play_arrow_rounded, color: Colors.black, size: 34),
              ),
            ),
          if (widget.badge != null)
            Positioned(
              left: 12,
              bottom: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(8)),
                child: Text(widget.badge!, style: AppText.label(context, color: Colors.white)),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final url = widget.exercise.youtubeUrl;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: _player != null
                ? YoutubePlayer(controller: _player!, aspectRatio: 16 / 9)
                : _thumb(),
          ),
        ),
        if (url != null)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
              icon: const Icon(Icons.open_in_new, size: 16),
              label: const Text('Buka di YouTube'),
            ),
          ),
      ],
    );
  }
}

/// Bottom sheet "Lihat contoh": video, lalu langkah (cadangan saat offline).
Future<void> showExampleSheet(BuildContext context, Exercise exercise) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text('CONTOH · ${exercise.name.toUpperCase()}',
                        style: AppText.head(ctx, 20)),
                  ),
                  IconButton(
                      onPressed: () => Navigator.of(ctx).pop(), icon: const Icon(Icons.close)),
                ],
              ),
              const SizedBox(height: 8),
              ExampleVideo(exercise: exercise, autoStart: true),
              if (exercise.steps.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text('LANGKAH', style: AppText.label(ctx)),
                const SizedBox(height: 8),
                for (var i = 0; i < exercise.steps.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text('${i + 1}. ${exercise.steps[i]}',
                        style: AppText.body(ctx, 13.5, color: AppColors.textSecondary, height: 1.4)),
                  ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}