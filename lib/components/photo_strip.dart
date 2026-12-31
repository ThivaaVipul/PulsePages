import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:photo_view/photo_view.dart';
import 'package:pulsepages/theme.dart';

/// The photos of a day, side by side. Tapping one opens it.
class PhotoStrip extends StatelessWidget {
  final List<String> urls;

  const PhotoStrip({super.key, required this.urls});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 180,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        itemCount: urls.length,
        separatorBuilder: (context, index) => const SizedBox(width: 12),
        itemBuilder:
            (context, index) => AspectRatio(
              aspectRatio: 4 / 3,
              child: Semantics(
                button: true,
                label: 'Photo ${index + 1} of ${urls.length}',
                child: GestureDetector(
                  onTap:
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => _PhotoPage(urls, index),
                        ),
                      ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: CachedNetworkImage(
                      imageUrl: urls[index],
                      fit: BoxFit.cover,
                      placeholder:
                          (context, url) =>
                              const ColoredBox(color: AppColors.paperField),
                      errorWidget:
                          (context, url, error) => const ColoredBox(
                            color: AppColors.paperField,
                            child: Icon(
                              Icons.image_not_supported_outlined,
                              color: AppColors.paperMuted,
                            ),
                          ),
                    ),
                  ),
                ),
              ),
            ),
      ),
    );
  }
}

class _PhotoPage extends StatefulWidget {
  final List<String> urls;
  final int first;

  const _PhotoPage(this.urls, this.first);

  @override
  State<_PhotoPage> createState() => _PhotoPageState();
}

class _PhotoPageState extends State<_PhotoPage> {
  late final PageController _pages = PageController(initialPage: widget.first);

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: skyTheme,
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(backgroundColor: Colors.black),
        body: PageView.builder(
          controller: _pages,
          itemCount: widget.urls.length,
          itemBuilder:
              (context, index) => PhotoView(
                imageProvider: CachedNetworkImageProvider(widget.urls[index]),
              ),
        ),
      ),
    );
  }
}
