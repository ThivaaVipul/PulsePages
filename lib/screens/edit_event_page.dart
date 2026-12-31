import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:photo_view/photo_view.dart';
import 'dart:io';
import 'package:pulsepages/components/confirm.dart';
import 'package:pulsepages/components/pick_photo.dart';
import 'package:pulsepages/components/show_message.dart';
import 'package:pulsepages/services/backend_service.dart';
import 'package:pulsepages/theme.dart';

class EditEventPage extends StatefulWidget {
  final Map<String, dynamic> eventData;
  final DocumentReference eventRef;

  const EditEventPage({
    super.key,
    required this.eventData,
    required this.eventRef,
  });

  @override
  // ignore: library_private_types_in_public_api
  _EditEventPageState createState() => _EditEventPageState();
}

class _EditEventPageState extends State<EditEventPage> {
  late TextEditingController _descriptionController;
  late TextEditingController _captionController;
  late TextEditingController _placeNameController;
  late TextEditingController _placeAddressController;

  File? _newImage;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _descriptionController = TextEditingController(
      text: widget.eventData['description'],
    );
    _captionController = TextEditingController(
      text: widget.eventData['caption'],
    );
    _placeNameController = TextEditingController(
      text: widget.eventData['placeName'] ?? '',
    );
    _placeAddressController = TextEditingController(
      text: widget.eventData['placeAddress'] ?? '',
    );
  }

  Future<void> _changePhoto() async {
    final photo = await pickPhoto(context);
    if (photo != null && mounted) setState(() => _newImage = photo);
  }

  /// The event is already saved or gone, so there's nothing the user can do if
  /// this fails.
  Future<void> _deleteImage(String imageUrl) async {
    try {
      await BackendService.deleteImage(imageUrl);
    } catch (e) {
      debugPrint('Deleting the photo failed: $e');
    }
  }

  Future<void> updateEvent() => _finish(
    message: 'Event saved',
    problem: "Couldn't save. Try again.",
    () async {
      final String? oldImageUrl = widget.eventData['imageUrl'];
      String? imageUrl = oldImageUrl;

      if (_newImage != null) {
        imageUrl = await BackendService.uploadImage(_newImage!);
      }

      await widget.eventRef.update({
        'description': _descriptionController.text,
        // An AI caption can arrive while this page is open. Don't replace it
        // with the old text.
        if (_captionController.text != (widget.eventData['caption'] ?? ''))
          'caption': _captionController.text,
        'placeName': _placeNameController.text,
        'placeAddress': _placeAddressController.text,
        'imageUrl': imageUrl,
      });

      // Only remove the old image once the event points to the new one.
      if (_newImage != null && oldImageUrl != null) {
        await _deleteImage(oldImageUrl);
      }
    },
  );

  Future<void> deleteEvent() async {
    FocusScope.of(context).unfocus();
    if (!await confirmDelete(context, 'Delete this event?') || !mounted) return;

    await _finish(
      message: 'Event deleted',
      problem: "Couldn't delete. Try again.",
      () async {
        // Only remove the image once the event is gone.
        await widget.eventRef.delete();
        if (widget.eventData['imageUrl'] != null) {
          await _deleteImage(widget.eventData['imageUrl']);
        }
      },
    );
  }

  /// Runs [action] and closes the page. If it fails, the page stays open, so
  /// nothing the user typed is lost.
  Future<void> _finish(
    Future<void> Function() action, {
    required String message,
    required String problem,
  }) async {
    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);

    try {
      await action();
      if (!mounted) return;
      showMessage(context, message);
      Navigator.pop(context);
    } catch (e) {
      debugPrint('$problem $e');
      if (!mounted) return;
      showMessage(context, problem);
      setState(() => _isLoading = false);
    }
  }

  void _showFullImage(String imageUrl) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (context) => Scaffold(
              backgroundColor: Colors.black,
              appBar: AppBar(
                backgroundColor: Colors.black,
                iconTheme: const IconThemeData(color: Colors.white),
              ),
              body: Center(
                child: PhotoView(
                  imageProvider:
                      imageUrl.startsWith('http')
                          ? NetworkImage(imageUrl)
                          : FileImage(File(imageUrl)) as ImageProvider,
                  backgroundDecoration: const BoxDecoration(
                    color: Colors.black,
                  ),
                ),
              ),
            ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: paperTheme,
      child: Scaffold(
        appBar: AppBar(
          title: const Text(
            'Edit event',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          scrolledUnderElevation: 0,
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: FilledButton(
                onPressed: _isLoading ? null : updateEvent,
                child: Text(_isLoading ? 'Saving…' : 'Save'),
              ),
            ),
          ],
        ),
        body: AbsorbPointer(
          absorbing: _isLoading,
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  _buildPhoto(),
                  _buildField('What happened', _descriptionController),
                  _buildField('Caption', _captionController),
                  _buildField('Place', _placeNameController),
                  _buildField('Address', _placeAddressController),
                  Center(
                    child: TextButton(
                      onPressed: deleteEvent,
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.dangerOnPaper,
                      ),
                      child: const Text('Delete event'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildField(String label, TextEditingController controller) =>
      TextField(
        controller: controller,
        minLines: 1,
        maxLines: 5,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(labelText: label),
      );

  Widget _buildPhoto() {
    final String? imageUrl = widget.eventData['imageUrl'];
    final newImage = _newImage;
    if (newImage == null && imageUrl == null) {
      return Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: _changePhoto,
          icon: const Icon(Icons.photo_camera_outlined, size: 20),
          label: const Text('Add photo'),
        ),
      );
    }
    return Stack(
      alignment: Alignment.bottomRight,
      children: [
        GestureDetector(
          onTap: () => _showFullImage(newImage?.path ?? imageUrl!),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image(
              image:
                  newImage != null
                      ? FileImage(newImage)
                      : NetworkImage(imageUrl!) as ImageProvider,
              width: double.infinity,
              height: 200,
              fit: BoxFit.cover,
              errorBuilder:
                  (context, error, stack) => const SizedBox(
                    height: 200,
                    child: ColoredBox(color: AppColors.paperField),
                  ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(8),
          child: FilledButton(
            onPressed: _changePhoto,
            child: const Text('Change photo'),
          ),
        ),
      ],
    );
  }
}
