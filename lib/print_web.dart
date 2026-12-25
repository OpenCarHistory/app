import 'dart:js_interop';

@JS('ochPrint')
external void _print(JSString? payload);

void printSummary(String? payload) => _print(payload?.toJS);
