import 'purchase_file.dart';
import 'saved_format.dart';

/// One text kept by the browser on this device. Both methods may throw when
/// the browser blocks storage or has no space left.
abstract interface class FileStore {
  String? read();

  /// Null removes the text.
  void write(String? text);
}

enum SavingState {
  on,

  /// Turned off by the user. Only this choice is stored.
  off,

  /// The browser offers no storage, blocks it or has no space left.
  unavailable,

  /// The saved text is damaged or comes from a newer version of the app.
  unreadable,

  /// Another tab saved other files since this page last read or wrote them.
  conflict,
}

/// Keeps the files of a session in a [FileStore]. Never overwrites a text that
/// this page has neither read nor written, unless the user asks for it.
class Saving {
  Saving(this._session, this._store);

  static const _off = 'off';

  final PurchaseSession _session;
  final FileStore? _store;
  String? _last;
  SavingState _state = SavingState.unavailable;
  SavingState get state => _state;

  /// True if leaving the page would lose something.
  bool get wouldLose {
    save();
    return _session.hasData && _state != SavingState.on;
  }

  /// Shows the saved files in place of the current ones.
  void restore() => _attempt((store) {
    final text = store.read();
    if (text == _off) {
      _state = SavingState.off;
    } else {
      try {
        _session.show(
          text == null ? PurchaseSession.empty() : decodeFiles(text),
        );
        _state = SavingState.on;
      } on FormatException {
        _state = SavingState.unreadable;
      }
    }
    _last = text;
  });

  void save() {
    if (_state != SavingState.on && _state != SavingState.unavailable) return;
    _attempt((store) {
      final text = _session.hasData ? encodeFiles(_session.files) : null;
      if (text == _last && _state == SavingState.on) return;
      final found = store.read();
      if (found == _off && _last != _off) {
        // Turned off in another tab.
        _last = found;
        _state = SavingState.off;
        return;
      }
      if (found != _last && found != text) {
        _state = SavingState.conflict;
        return;
      }
      if (found != text) store.write(text);
      _last = text;
      _state = SavingState.on;
    });
  }

  /// Saves the displayed files over whatever is stored, unless saving is off.
  void replace() {
    if (_state == SavingState.off) return;
    _attempt((store) {
      _last = store.read();
      _state = _last == _off ? SavingState.off : SavingState.on;
    });
    save();
  }

  void turnOff() => _attempt((store) {
    // The files go first, in case the browser refuses the second step.
    store.write(null);
    store.write(_off);
    _last = _off;
    _state = SavingState.off;
  });

  void turnOn() {
    _state = SavingState.on;
    save();
  }

  void _attempt(void Function(FileStore store) action) {
    final store = _store;
    if (store == null) return;
    try {
      action(store);
    } catch (_) {
      _state = SavingState.unavailable;
    }
  }
}
