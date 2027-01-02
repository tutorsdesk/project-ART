/// Linear undo/redo over whole snapshots. A new change drops the redo tail.
/// Keeps at most [limit] snapshots so memory stays bounded.
final class EditHistory<T> {
  EditHistory(T initial, {this.limit = 100})
      : _states = <T>[initial],
        _index = 0;

  final int limit;
  final List<T> _states;
  int _index;

  T get present => _states[_index];

  bool get canUndo => _index > 0;

  bool get canRedo => _index < _states.length - 1;

  /// Records [next] as the new present and drops anything after it.
  void push(T next) {
    if (_index < _states.length - 1) {
      _states.removeRange(_index + 1, _states.length);
    }
    _states.add(next);
    _index = _states.length - 1;
    while (_states.length > limit) {
      _states.removeAt(0);
      _index -= 1;
    }
  }

  /// Steps back one snapshot and returns the new present.
  T undo() {
    if (canUndo) {
      _index -= 1;
    }
    return present;
  }

  /// Steps forward one snapshot and returns the new present.
  T redo() {
    if (canRedo) {
      _index += 1;
    }
    return present;
  }
}
