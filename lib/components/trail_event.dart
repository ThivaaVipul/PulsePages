import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pulsepages/models/day_event.dart';
import 'package:pulsepages/theme.dart';

/// One event next to its star on the [DayTrail].
class TrailEvent extends StatelessWidget {
  final DayEvent event;
  final bool isNewest;
  final bool isWritingCaption;
  final VoidCallback onOpen;
  final VoidCallback onRetryCaption;

  const TrailEvent({
    super.key,
    required this.event,
    required this.isNewest,
    required this.isWritingCaption,
    required this.onOpen,
    required this.onRetryCaption,
  });

  /// Like "7:40 am". The font has no narrow space, which DateFormat uses.
  String get _time => DateFormat(
    'h:mm a',
  ).format(event.time).toLowerCase().replaceAll('\u202f', ' ');

  @override
  Widget build(BuildContext context) {
    const details = TextStyle(
      fontSize: 13,
      height: 20 / 13,
      color: AppColors.muted,
    );
    final placeName = event.placeName ?? '';

    return InkWell(
      onTap: onOpen,
      borderRadius: BorderRadius.circular(6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // A long place goes below the time.
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 12,
            children: [
              Text(_time, style: details),
              if (placeName.isNotEmpty)
                Text(
                  placeName,
                  style: details,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
            ],
          ),
          Text(
            event.description,
            style: TextStyle(
              fontSize: isNewest ? 22 : 18,
              height: isNewest ? 30 / 22 : 24 / 18,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          if (event.imageUrl != null) _buildPhoto(event.imageUrl!),
          _buildCaption(),
        ],
      ),
    );
  }

  Widget _buildPhoto(String url) {
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 4),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: AspectRatio(
          aspectRatio: 2,
          child: CachedNetworkImage(
            imageUrl: url,
            fit: BoxFit.cover,
            placeholder:
                (context, url) => const ColoredBox(color: AppColors.glass),
            errorWidget:
                (context, url, error) => const ColoredBox(
                  color: AppColors.glass,
                  child: Icon(
                    Icons.image_not_supported_outlined,
                    color: AppColors.muted,
                  ),
                ),
          ),
        ),
      ),
    );
  }

  Widget _buildCaption() {
    const style = TextStyle(
      fontSize: 14,
      height: 21 / 14,
      color: AppColors.soft,
    );
    final caption = event.caption;

    if (caption != null) {
      if (caption.isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(top: 4),
        // Tapping the event shows all of it.
        child: Text(
          caption,
          style: style,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      );
    }
    if (isWritingCaption) {
      return Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(
          'Writing a caption…',
          style: style.copyWith(color: AppColors.muted),
        ),
      );
    }
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        const Text("Caption didn't load.", style: style),
        TextButton(
          onPressed: onRetryCaption,
          style: TextButton.styleFrom(
            minimumSize: const Size(48, 48),
            padding: const EdgeInsets.symmetric(horizontal: 8),
            textStyle: const TextStyle(
              fontFamily: 'Manrope',
              fontSize: 14,
              fontWeight: FontWeight.w700,
              decoration: TextDecoration.underline,
            ),
          ),
          child: const Text('Try again'),
        ),
      ],
    );
  }
}
