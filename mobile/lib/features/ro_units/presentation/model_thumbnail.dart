import 'dart:convert';
import 'package:flutter/material.dart';

class ModelThumbnail extends StatelessWidget {
  final String encoded;
  const ModelThumbnail(this.encoded, {super.key});

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 40,
    child: Image.memory(
      base64Decode(encoded),
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined),
    ),
  );
}
