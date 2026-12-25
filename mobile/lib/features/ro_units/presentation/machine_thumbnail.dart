import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/providers/auth_provider.dart';
import '../../../core/constants/app_colors.dart';

class MachineThumbnail extends ConsumerStatefulWidget {
  final String path;
  const MachineThumbnail({super.key, required this.path});

  @override
  ConsumerState<MachineThumbnail> createState() => _MachineThumbnailState();
}

class _MachineThumbnailState extends ConsumerState<MachineThumbnail> {
  late Future<Response<Uint8List>> image = _load();

  Future<Response<Uint8List>> _load() => ref
      .read(apiClientProvider)
      .dio
      .get<Uint8List>(
        widget.path,
        options: Options(responseType: ResponseType.bytes),
      );

  @override
  void didUpdateWidget(MachineThumbnail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.path != oldWidget.path) {
      image = _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 64,
      child: ClipRRect(
        borderRadius: AppLayout.corners,
        child: FutureBuilder<Response<Uint8List>>(
          future: image,
          builder: (context, snapshot) => snapshot.hasData
              ? Image.memory(
                  snapshot.data!.data!,
                  fit: BoxFit.cover,
                  cacheWidth: 192,
                  errorBuilder: (_, _, _) =>
                      const Icon(Icons.broken_image_outlined),
                )
              : const Icon(Icons.image_outlined),
        ),
      ),
    );
  }
}
