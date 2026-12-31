import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:photo_view/photo_view.dart';

/// Shows the photos of a day on the full screen.
class PhotoPage extends StatefulWidget {
  final List<String> urls;
  final int first;

  const PhotoPage({super.key, required this.urls, required this.first});

  @override
  State<PhotoPage> createState() => _PhotoPageState();
}

class _PhotoPageState extends State<PhotoPage> {
  late final PageController _pages = PageController(initialPage: widget.first);

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
      ),
      body: PageView.builder(
        controller: _pages,
        itemCount: widget.urls.length,
        itemBuilder:
            (context, index) => PhotoView(
              imageProvider: CachedNetworkImageProvider(widget.urls[index]),
            ),
      ),
    );
  }
}
