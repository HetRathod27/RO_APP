import 'dart:io';
import 'dart:typed_data';
import 'package:path_provider/path_provider.dart';

class PendingUpload {
  final String scope;
  final Directory? root;
  PendingUpload(this.scope, {this.root});
  Future<File> file() async {
    final dir = root ?? await getApplicationSupportDirectory();
    return File('${dir.path}/pending-${Uri.encodeComponent(scope)}');
  }

  Future<void> save(String id, Uint8List data) async {
    final target = await file();
    final staging = File('${target.path}.tmp');
    final bytes = BytesBuilder(copy: false)
      ..add(id.codeUnits)
      ..add(data);
    await staging.writeAsBytes(bytes.takeBytes(), flush: true);
    await staging.rename(target.path);
  }

  Future<(String, Uint8List)?> read() async {
    final target = await file();
    if (!await target.exists()) return null;
    final data = await target.readAsBytes();
    return (String.fromCharCodes(data, 0, 36), Uint8List.sublistView(data, 36));
  }

  Future<void> clear(String id) async {
    final target = await file();
    if (await target.exists() && (await read())?.$1 == id) {
      await target.delete();
    }
  }
}
