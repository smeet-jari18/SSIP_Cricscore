import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:cricscore_flutter/core/diagnostics/debug_error_collector.dart';

/// Describes a single operation in a Firestore batch or transaction.
class FirestoreOp {
  final String path;
  final String type; // 'set', 'update', 'delete', 'get'
  final Map<String, dynamic>? payload;

  const FirestoreOp({
    required this.path,
    required this.type,
    this.payload,
  });

  @override
  String toString() =>
      '[${type.toUpperCase()}] $path${payload != null ? ' => $payload' : ''}';
}

/// Debug-only wrapper around Firestore operations that prints the operation,
/// path(s), and payload(s) when permission-denied is encountered.
Future<T> guardFirestore<T>({
  required String operation,
  String? path,
  Map<String, dynamic>? payload,
  List<FirestoreOp>? operations,
  required Future<T> Function() call,
}) async {
  try {
    return await call();
  } on FirebaseException catch (e) {
    if (kDebugMode) {
      DebugErrorCollector.record(
        source: 'Firestore',
        error: e.message ?? e.toString(),
        operation: operation,
        path: path ?? (operations != null ? operations.map((o) => o.path).join(', ') : null),
        code: e.code,
        type: 'FirebaseException',
      );
    }
    if (kDebugMode && e.code == 'permission-denied') {
      final buffer = StringBuffer();
      buffer.writeln('====================================================');
      buffer.writeln('[FIRESTORE PERMISSION-DENIED] Operation: $operation');
      buffer.writeln('Error Message: ${e.message}');
      if (operations != null && operations.isNotEmpty) {
        buffer.writeln(
            'Batch / Transaction Operations (${operations.length} total):');
        for (var i = 0; i < operations.length; i++) {
          final op = operations[i];
          buffer.writeln('  [#${i + 1}] ${op.type.toUpperCase()}: ${op.path}');
          if (op.payload != null) {
            buffer.writeln('       Payload: ${op.payload}');
          }
        }
      } else if (path != null) {
        buffer.writeln('Single Operation Path: $path');
        if (payload != null) {
          buffer.writeln('Payload: $payload');
        }
      }
      buffer.writeln('====================================================');
      debugPrint(buffer.toString());
    }
    rethrow;
  }
}

Stream<T> guardFirestoreStream<T>({
  required String operation,
  required String path,
  required Stream<T> Function() stream,
}) {
  return stream().handleError((err) {
    if (kDebugMode) {
      DebugErrorCollector.record(
        source: 'FirestoreStream',
        error: err.toString(),
        operation: operation,
        path: path,
        code: err is FirebaseException ? err.code : null,
        type: err.runtimeType.toString(),
      );
    }
    if (kDebugMode && err is FirebaseException && err.code == 'permission-denied') {
      debugPrint(
        '[FIRESTORE PERMISSION-DENIED] '
        'Op: $operation (Stream) | Path: $path | Error: ${err.message}',
      );
    }
    throw err;
  });
}
