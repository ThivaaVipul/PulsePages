// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:photo_view/photo_view.dart';
import 'dart:io';
import 'package:pulsepages/components/confirm_delete.dart';
import 'package:pulsepages/components/pick_photo.dart';
import 'package:pulsepages/services/backend_service.dart';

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

  Future<void> _deleteImage(String imageUrl) async {
    try {
      await BackendService.deleteImage(imageUrl);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to delete image: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> updateEvent() async {
    FocusScope.of(context).unfocus();

    setState(() {
      _isLoading = true;
    });

    try {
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

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Event updated successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update event: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        Navigator.pop(context);
      }
    }
  }

  Future<void> deleteEvent() async {
    FocusScope.of(context).unfocus();

    if (!await confirmDelete(context, 'Delete this event?') || !mounted) return;

    setState(() {
      _isLoading = true;
    });

    try {
      // Only remove the image once the event is gone.
      await widget.eventRef.delete();
      if (widget.eventData['imageUrl'] != null) {
        await _deleteImage(widget.eventData['imageUrl']);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Event deleted successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to delete event: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        Navigator.pop(context);
      }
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
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Edit Event",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: Theme.of(context).primaryColor,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.white, Colors.grey.shade100],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: GestureDetector(
          onTap: () {
            FocusScope.of(context).unfocus();
          },
          behavior: HitTestBehavior.opaque,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Edit Your Event",
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),

                TextField(
                  controller: _descriptionController,
                  decoration: InputDecoration(
                    labelText: "Event Description",
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 16),

                // Event Caption
                TextField(
                  controller: _captionController,
                  decoration: InputDecoration(
                    labelText: "Event Caption",
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  maxLines: 5,
                ),
                const SizedBox(height: 16),

                // Place Name
                TextField(
                  controller: _placeNameController,
                  decoration: InputDecoration(
                    labelText: "Place Name",
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
                const SizedBox(height: 16),

                // Place Address
                TextField(
                  controller: _placeAddressController,
                  decoration: InputDecoration(
                    labelText: "Place Address",
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
                const SizedBox(height: 16),

                // Image Section
                if (widget.eventData['imageUrl'] != null || _newImage != null)
                  Column(
                    children: [
                      GestureDetector(
                        onTap:
                            () => _showFullImage(
                              _newImage != null
                                  ? _newImage!.path
                                  : widget.eventData['imageUrl'],
                            ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child:
                              _newImage != null
                                  ? Image.file(
                                    _newImage!,
                                    width: double.infinity,
                                    height: 200,
                                    fit: BoxFit.cover,
                                  )
                                  : Image.network(
                                    widget.eventData['imageUrl'],
                                    width: double.infinity,
                                    height: 200,
                                    fit: BoxFit.cover,
                                  ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      GestureDetector(
                        onTap: _changePhoto,
                        child: Container(
                          height: 50,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: Colors.grey[200],
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey.shade400),
                          ),
                          child: Center(
                            child: Text(
                              'Change Image',
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                  )
                else
                  GestureDetector(
                    onTap: _changePhoto,
                    child: Container(
                      height: 180,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.grey[200],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade400),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.add_a_photo,
                            size: 50,
                            color: Colors.grey.shade600,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            "Tap to add an image",
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                const SizedBox(height: 20),

                // Save and Delete Buttons
                _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: deleteEvent,
                            icon: const Icon(Icons.delete, color: Colors.white),
                            label: const Text(
                              "Delete",
                              style: TextStyle(color: Colors.white),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: updateEvent,
                            icon: const Icon(Icons.save, color: Colors.white),
                            label: const Text(
                              "Save",
                              style: TextStyle(color: Colors.white),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Theme.of(context).primaryColor,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
