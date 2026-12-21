import 'dart:typed_data';
import '../../../core/constants/app_colors.dart';
import 'pending_io.dart' if (dart.library.js_interop) 'pending_web.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/network/api_client.dart';
import '../../auth/providers/auth_provider.dart';
import '../../../app/localization/app_localization.dart';

class ProductPhotos extends ConsumerStatefulWidget {
  final String product;
  const ProductPhotos({super.key, required this.product});
  @override
  ConsumerState<ProductPhotos> createState() => _ProductPhotosState();
}

class _ProductPhotosState extends ConsumerState<ProductPhotos> {
  String get path => '/products/${widget.product}/photos';
  Dio get client => ref.read(apiClientProvider).dio;
  late Future<List> images = fetch();
  Future<List> fetch() async => (await client.get<List>(path)).data!;
  final thumbs = <String, Future<Uint8List>>{};
  Future<Uint8List> bytes(String id, String size) async =>
      (await client.get<Uint8List>(
        '$path/$id/$size',
        options: Options(responseType: ResponseType.bytes),
      )).data!;
  XFile? retry;
  String? uploadId;
  late final PendingUpload pending;
  bool busy = true;
  @override
  void initState() {
    super.initState();
    final user = ref.read(authProvider).user!;
    pending = PendingUpload('${user.businessId}:${user.id}:${widget.product}');
    restore();
  }

  Future<void> restore() async {
    try {
      final file = await pending.read();
      if (file != null) {
        uploadId = file.$1;
        retry = XFile.fromData(file.$2);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(gu ? 'ફોટો ફરી પસંદ કરો' : 'Select the photo again'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  bool get gu => Localizations.localeOf(context).languageCode == 'gu';
  Future<void> upload(ImageSource? source) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      if (source != null) {
        retry = await ImagePicker().pickImage(
          source: source,
          maxHeight: 1600,
          maxWidth: 1600,
          imageQuality: 80,
          requestFullMetadata: false,
        );
        uploadId = newRequestId();
      }
      if (retry == null) return;
      final data = await retry!.readAsBytes();
      await pending.save(uploadId!, data);
      if (!mounted) return;
      await client.post(
        '$path/$uploadId',
        data: FormData.fromMap({
          'photo': MultipartFile.fromBytes(data, filename: 'product.jpg'),
        }),
      );
      await pending.clear(uploadId!);
      retry = null;
      if (mounted) images = fetch();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.tr('ui_retry'))));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(gu ? 'ફોટા' : 'Product photos')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (busy)
          const LinearProgressIndicator()
        else if (retry != null) ...[
          Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    gu
                        ? 'અધૂરો ફોટો અપલોડ બાકી છે'
                        : 'Pending photo ready to retry',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 160),
                    child: FutureBuilder<Uint8List>(
                      future: retry!.readAsBytes(),
                      builder: (context, snap) => snap.hasData
                          ? Image.memory(snap.data!, fit: BoxFit.contain)
                          : const SizedBox.shrink(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton(
                          onPressed: () => upload(null),
                          child: Text(context.tr('ui_retry')),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton(
                        onPressed: () async {
                          final id = uploadId;
                          if (id != null) await pending.clear(id);
                          if (mounted) {
                            setState(() {
                              retry = null;
                              uploadId = null;
                            });
                          }
                        },
                        child: Text(gu ? 'રદ કરો' : 'Discard'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ] else
          Wrap(
            spacing: 12,
            children: [
              FilledButton.icon(
                onPressed: () => upload(ImageSource.camera),
                icon: const Icon(Icons.camera_alt_outlined),
                label: Text(gu ? 'કેમેરા' : 'Camera'),
              ),
              OutlinedButton.icon(
                onPressed: () => upload(ImageSource.gallery),
                icon: const Icon(Icons.image_outlined),
                label: Text(gu ? 'ગેલેરી' : 'Gallery'),
              ),
            ],
          ),
        FutureBuilder<List>(
          future: images,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return TextButton(
                onPressed: () => setState(() {
                  images = fetch();
                }),
                child: Text(context.tr('ui_retry')),
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.data!.isEmpty) {
              return Text(gu ? 'ફોટા નથી' : 'No photos');
            }
            return Column(
              children: [
                for (final item in snapshot.data!)
                  preview(
                    item['id'] as String,
                    isPrimary: item['isPrimary'] == true,
                  ),
              ],
            );
          },
        ),
      ],
    ),
  );
  Widget preview(String id, {bool isPrimary = false}) => Row(
    children: [
      Expanded(
        child: InkWell(
          onTap: () => showDialog<void>(
            context: context,
            builder: (context) => Dialog(
              child: InteractiveViewer(child: photo(bytes(id, 'full'))),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: ClipRRect(
              borderRadius: AppLayout.corners,
              child: ColoredBox(
                color: AppColors.surfaceDim,
                child: AspectRatio(
                  aspectRatio: 4 / 3,
                  child: photo(
                    thumbs.putIfAbsent(id, () => bytes(id, 'thumb')),
                    cacheWidth: 600,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      if (ref.watch(authProvider.select((s) => s.isOwner))) ...[
        IconButton(
          tooltip: gu ? 'મુખ્ય ફોટો' : 'Primary photo',
          icon: Icon(
            isPrimary ? Icons.star_rounded : Icons.star_border_rounded,
            color: isPrimary ? Colors.amber : null,
          ),
          onPressed: isPrimary
              ? null
              : () async {
                  try {
                    await client.post('$path/$id/primary', data: const {});
                    if (mounted) {
                      setState(() {
                        images = fetch();
                      });
                    }
                  } catch (_) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(context.tr('ui_retry'))),
                      );
                    }
                  }
                },
        ),
        IconButton(
          icon: const Icon(Icons.delete_outline),
          onPressed: () async {
            final yes = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: Text(gu ? 'ફોટો દૂર કરવો?' : 'Remove photo?'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: Text(
                      MaterialLocalizations.of(ctx).cancelButtonLabel,
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: Text(gu ? 'દૂર કરો' : 'Remove'),
                  ),
                ],
              ),
            );
            if (!mounted || yes != true) return;
            try {
              await client.delete('$path/$id');
              if (mounted) {
                setState(() {
                  images = fetch();
                });
              }
            } catch (_) {
              if (mounted) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text(context.tr('ui_retry'))));
              }
            }
          },
        ),
      ],
    ],
  );
  Widget photo(Future<Uint8List> data, {int? cacheWidth}) =>
      FutureBuilder<Uint8List>(
        future: data,
        builder: (context, snapshot) => snapshot.hasData
            ? Image.memory(
                snapshot.data!,
                fit: BoxFit.contain,
                cacheWidth: cacheWidth,
                errorBuilder: (_, __, ___) =>
                    const Icon(Icons.broken_image_outlined),
              )
            : snapshot.hasError
            ? const Icon(Icons.broken_image)
            : const LinearProgressIndicator(),
      );
}
