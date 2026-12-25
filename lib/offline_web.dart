import 'dart:js_interop';

@JS('ochOffline')
external JSPromise<JSString> _offline(JSString action);

Future<String> offlineAction(String action) async =>
    (await _offline(action.toJS).toDart).toDart;
