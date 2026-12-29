import 'dart:js_interop';

@JS('addEventListener')
external void _listen(JSString type, JSFunction listener);

@JS('removeEventListener')
external void _forget(JSString type, JSFunction listener);

extension type _ExitEvent(JSObject _) implements JSObject {
  external void preventDefault();
  external set returnValue(JSString value);
}

/// Lets the browser ask its own question before the page goes away, only if
/// [hasData] is true at that moment. Nothing is stored and the browser never
/// receives the input. Returns the function that stops listening.
void Function() confirmExit(bool Function() hasData) {
  void ask(_ExitEvent event) {
    if (!hasData()) return;
    event.preventDefault();
    // Older Chromium-based browsers ignore preventDefault here. The text is
    // never displayed.
    event.returnValue = 'true'.toJS;
  }

  final type = 'beforeunload'.toJS;
  final listener = ask.toJS;
  _listen(type, listener);
  return () => _forget(type, listener);
}
