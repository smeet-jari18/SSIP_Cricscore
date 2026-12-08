import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('lib/ contains no generic "Defending team" or "Chasing team" labels', () {
    final libDir = Directory('lib');
    expect(libDir.existsSync(), isTrue, reason: 'lib directory must exist');

    final dartFiles = libDir
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));

    for (final file in dartFiles) {
      final content = file.readAsStringSync();
      expect(
        content.contains('Defending team'),
        isFalse,
        reason: 'Found "Defending team" in ${file.path}',
      );
      expect(
        content.contains('Chasing team'),
        isFalse,
        reason: 'Found "Chasing team" in ${file.path}',
      );
    }
  });
}
