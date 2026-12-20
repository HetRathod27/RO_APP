import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:sterling_ro/features/ro_units/presentation/pending_io.dart';

void main() {
  test(
    'A retry survives recreation and remains private to a tenant, user and product',
    () async {
      final dir = await Directory.systemTemp.createTemp('sterling-upload-test');
      final queue = PendingUpload('a:user:p', root: dir);
      const id = '00000000-0000-4000-8000-000000000001';
      await queue.save(id, Uint8List.fromList([1, 2, 3]));
      for (final other in ['b:user:p', 'a:user2:p', 'a:user:p2']) {
        expect(await PendingUpload(other, root: dir).read(), isNull);
      }
      final reopened = PendingUpload('a:user:p', root: dir);
      await reopened.clear('different');
      final record = await reopened.read();
      expect(record!.$1, id);
      expect(record.$2, [1, 2, 3]);
      await reopened.clear(id);
      expect(await queue.read(), isNull);
      await dir.delete();
    },
  );
}
