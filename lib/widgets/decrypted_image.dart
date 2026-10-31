import 'dart:typed_data';
import 'package:flutter/material.dart';

import '../services/encryption_service.dart';

/// Renders an image from file path; if the file is encrypted with AES (ENC: header),
/// it decrypts the bytes in-memory using the folder encryption key without writing
/// unencrypted bytes to disk.
class DecryptedImage extends StatefulWidget {
  final String imagePath;
  final String? folderId;
  final BoxFit fit;

  const DecryptedImage({
    super.key,
    required this.imagePath,
    this.folderId,
    this.fit = BoxFit.contain,
  });

  @override
  State<DecryptedImage> createState() => _DecryptedImageState();
}

class _DecryptedImageState extends State<DecryptedImage> {
  late Future<Uint8List> _imageBytesFuture;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(DecryptedImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imagePath != widget.imagePath || oldWidget.folderId != widget.folderId) {
      _load();
    }
  }

  void _load() {
    _imageBytesFuture = EncryptionService.loadImageBytes(
      widget.imagePath,
      folderId: widget.folderId,
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List>(
      future: _imageBytesFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.done && snapshot.hasData) {
          return Image.memory(
            snapshot.data!,
            fit: widget.fit,
          );
        } else if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.broken_image, size: 48, color: Colors.grey),
                const SizedBox(height: 8),
                Text(
                  'Failed to load image',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          );
        }
        return const Center(child: CircularProgressIndicator());
      },
    );
  }
}
