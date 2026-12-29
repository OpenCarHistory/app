import 'dart:js_interop';

import 'saving.dart';

@JS('ochFiles')
external _Files get _files;

extension type _Files(JSObject _) implements JSObject {
  external String? read();
  external void write(String? text);
  external JSPromise<JSBoolean> saveCopy(String text);
  external JSPromise<JSString?> openCopy();
}

class _BrowserStore implements FileStore {
  @override
  String? read() => _files.read();
  @override
  void write(String? text) => _files.write(text);
}

FileStore? browserStore() => _BrowserStore();

/// False if the user cancelled.
Future<bool> saveCopy(String text) async =>
    (await _files.saveCopy(text).toDart).toDart;

/// Null if the user cancelled. Throws if the chosen file is too large.
Future<String?> openCopy() async => (await _files.openCopy().toDart)?.toDart;
