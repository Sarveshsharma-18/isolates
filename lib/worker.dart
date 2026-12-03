import 'dart:isolate';

void workerEntry(SendPort mainSendPort) {
  // Receive messages from main isolate
  final receivePort = ReceivePort();

  // Send communication port to main isolate
  mainSendPort.send(receivePort.sendPort);

  receivePort.listen((message) {
    if (message is int) {
      // Heavy computation
      final result = message * message;

      // Send result back
      mainSendPort.send(result);
    }
  });
}
