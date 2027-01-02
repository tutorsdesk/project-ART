import 'package:flutter_test/flutter_test.dart';
import 'package:pathdan/paper/paper_history.dart';

void main() {
  test('undo and redo walk back and forth through snapshots', () {
    final EditHistory<int> h = EditHistory<int>(0);
    expect(h.canUndo, isFalse);
    h.push(1);
    h.push(2);
    expect(h.present, 2);
    expect(h.undo(), 1);
    expect(h.undo(), 0);
    expect(h.canUndo, isFalse);
    expect(h.redo(), 1);
    expect(h.redo(), 2);
    expect(h.canRedo, isFalse);
  });

  test('a new change after undo drops the redo tail', () {
    final EditHistory<String> h = EditHistory<String>('a');
    h.push('b');
    h.push('c');
    h.undo();
    h.push('d');
    expect(h.canRedo, isFalse);
    expect(h.undo(), 'b');
    expect(h.redo(), 'd');
  });

  test('history keeps at most the limit and still undoes the newest', () {
    final EditHistory<int> h = EditHistory<int>(0, limit: 3);
    for (int i = 1; i <= 10; i++) {
      h.push(i);
    }
    expect(h.present, 10);
    expect(h.undo(), 9);
    expect(h.undo(), 8);
    expect(h.canUndo, isFalse);
  });
}
