import 'dart:js_interop';
import 'dart:typed_data';

@JS('caches.open')
external JSPromise<_Cache> _open(String key);
extension type _Cache(JSObject _) implements JSObject {
  external JSPromise<JSAny?> put(String key, _Response value);
  external JSPromise<_Response?> match(String key);
  external JSPromise<JSBoolean> delete(String key);
}
@JS('Response')
extension type _Response._(JSObject _) implements JSObject {
  external _Response(JSUint8Array bytes);
  external JSPromise<JSArrayBuffer> arrayBuffer();
}

class PendingUpload {
  final String scope;
  PendingUpload(this.scope);
  String get path => Uri.base
      .resolve('/pending-photo/${Uri.encodeComponent(scope)}')
      .toString();
  Future<_Cache> get _cache => _open('sterling-photo-retry-v1').toDart;
  Future<void> save(String id, Uint8List data) async {
    final bytes = BytesBuilder(copy: false)
      ..add(id.codeUnits)
      ..add(data);
    await (await _cache).put(path, _Response(bytes.takeBytes().toJS)).toDart;
  }

  Future<(String, Uint8List)?> read() async {
    final response = await (await _cache).match(path).toDart;
    if (response == null) return null;
    final data = (await response.arrayBuffer().toDart).toDart.asUint8List();
    return (String.fromCharCodes(data, 0, 36), Uint8List.sublistView(data, 36));
  }

  Future<void> clear(String id) async {
    if ((await read())?.$1 == id) {
      await (await _cache).delete(path).toDart;
    }
  }
}
