import 'dart:async';
import 'dart:convert';
import 'dart:isolate';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'worker.dart';

class IsolateService {
  final Dio dio = Dio();

  // --------------------------------
  // 1. ISOLATE.RUN
  // --------------------------------

  Future<List<dynamic>> fetchUsingRun() async {
    final response = await dio.get(
      'https://jsonplaceholder.typicode.com/users',
      options: Options(responseType: ResponseType.plain),
    );

    final jsonString = response.data as String;

    // One-time background computation
    final users = await Isolate.run(() {
      return jsonDecode(jsonString) as List<dynamic>;
    });

    return users;
  }

  // --------------------------------
  // 2. COMPUTE
  // --------------------------------

  Future<List<dynamic>> fetchUsingCompute() async {
    final response = await dio.get(
      'https://jsonplaceholder.typicode.com/users',
      options: Options(responseType: ResponseType.plain),
    );

    final jsonString = response.data as String;

    // Background parsing on native platforms
    final users = await compute(parseUsers, jsonString);

    return users;
  }

  // Top-level parsing function
  static List<dynamic> parseUsers(String jsonString) {
    return jsonDecode(jsonString) as List<dynamic>;
  }

  // --------------------------------
  // 3. ISOLATE.SPAWN
  // --------------------------------

  Isolate? isolate;
  SendPort? workerSendPort;

  final ReceivePort mainReceivePort = ReceivePort();

  final StreamController<int> resultController =
      StreamController<int>.broadcast();

  Stream<int> get results => resultController.stream;

  Future<void> startWorker() async {
    if (isolate != null) return;

    final ready = Completer<SendPort>();

    mainReceivePort.listen((message) {
      if (message is SendPort) {
        if (!ready.isCompleted) {
          ready.complete(message);
        }
      } else if (message is int) {
        resultController.add(message);
      }
    });

    isolate = await Isolate.spawn(workerEntry, mainReceivePort.sendPort);

    workerSendPort = await ready.future;
  }

  void sendNumber(int number) {
    workerSendPort?.send(number);
  }

  void stopWorker() {
    isolate?.kill(priority: Isolate.immediate);

    isolate = null;
    workerSendPort = null;
  }

  void dispose() {
    stopWorker();
    mainReceivePort.close();
    resultController.close();
  }
}
