import 'package:blob_flutter/configs/app/theme/blob_shape.dart';
import 'package:blob_flutter/configs/app/theme/blob_tokens.dart';
import 'package:blob_flutter/presentation/widgets/app_image.dart';
import 'package:blobatar/flutter.dart' as generated;
import 'package:flutter/material.dart';

/// Avatar in a blob. An uploaded picture wins, then the face generated from
/// [username], the same one the website draws. Never the identity provider's
/// picture.
class Blobatar extends StatelessWidget {
  const Blobatar({
    super.key,
    required this.username,
    this.imageUrl,
    this.size = 72,
  });

  final String username;
  final String? imageUrl;
  final double size;

  @override
  Widget build(BuildContext context) {
    final name = username.isEmpty ? 'blob' : username;
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: ClipPath(
          clipper: ShapeBorderClipper(shape: BlobBorder.of(name)),
          child: ColoredBox(
            color: context.blob.surfaceHigh,
            child: imageUrl != null
                ? AppImage(imageUrl, fit: BoxFit.cover, decodeWidth: size)
                : generated.Blobatar(name: name, size: size),
          ),
        ),
      ),
    );
  }
}
