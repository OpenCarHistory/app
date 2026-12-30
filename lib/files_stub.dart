import 'saving.dart';

/// Outside a browser, the files stay in memory.
FileStore? browserStore() => null;

Future<bool> saveCopy(String text) async =>
    throw UnsupportedError('No browser');
Future<String?> openCopy() async => throw UnsupportedError('No browser');
