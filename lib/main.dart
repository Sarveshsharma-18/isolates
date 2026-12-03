import 'dart:async';

import 'package:flutter/material.dart';

import 'isolate_service.dart';

void main() {
  runApp(
    const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: IsolateDemoScreen(),
    ),
  );
}

class IsolateDemoScreen extends StatefulWidget {
  const IsolateDemoScreen({super.key});

  @override
  State<IsolateDemoScreen> createState() => _IsolateDemoScreenState();
}

class _IsolateDemoScreenState extends State<IsolateDemoScreen> {
  final IsolateService service = IsolateService();

  List<dynamic> users = [];

  List<int> results = [];

  bool loading = false;

  StreamSubscription<int>? subscription;

  String message = 'Choose an operation';

  // --------------------------------
  // 1. RUN
  // --------------------------------

  Future<void> runIsolate() async {
    setState(() {
      loading = true;
      message = 'Running Isolate.run...';
    });

    try {
      final data = await service.fetchUsingRun();

      if (!mounted) return;

      setState(() {
        users = data;
        message = 'Isolate.run completed!';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        message = 'Error: $e';
      });
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  // --------------------------------
  // 2. COMPUTE
  // --------------------------------

  Future<void> runCompute() async {
    setState(() {
      loading = true;
      message = 'Running compute...';
    });

    try {
      final data = await service.fetchUsingCompute();

      if (!mounted) return;

      setState(() {
        users = data;
        message = 'Compute completed!';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        message = 'Error: $e';
      });
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  // --------------------------------
  // 3. SPAWN
  // --------------------------------

  Future<void> startSpawn() async {
    try {
      await service.startWorker();

      await subscription?.cancel();

      subscription = service.results.listen((result) {
        if (!mounted) return;

        setState(() {
          results.add(result);
          message = 'Worker processed successfully!';
        });
      });

      if (!mounted) return;

      setState(() {
        message = 'Background worker started!';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        message = 'Worker error: $e';
      });
    }
  }

  void sendToWorker() {
    service.sendNumber(10);
    service.sendNumber(20);
    service.sendNumber(30);

    setState(() {
      message = 'Sending numbers to worker...';
    });
  }

  void stopSpawn() {
    service.stopWorker();

    setState(() {
      message = 'Worker stopped!';
    });
  }

  @override
  void dispose() {
    subscription?.cancel();
    service.dispose();

    super.dispose();
  }

  // --------------------------------
  // UI
  // --------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Isolate Demo')),

      body: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,

          children: [
            ElevatedButton(
              onPressed: loading ? null : runIsolate,
              child: const Text('1. Isolate.run()'),
            ),

            ElevatedButton(
              onPressed: loading ? null : runCompute,
              child: const Text('2. Compute()'),
            ),

            ElevatedButton(
              onPressed: startSpawn,
              child: const Text('3. Start Isolate.spawn()'),
            ),

            ElevatedButton(
              onPressed: sendToWorker,
              child: const Text('Send Numbers to Worker'),
            ),

            ElevatedButton(
              onPressed: stopSpawn,
              child: const Text('Stop Worker'),
            ),

            const Divider(),

            Text(message, style: const TextStyle(fontWeight: FontWeight.bold)),

            if (loading) const LinearProgressIndicator(),

            const SizedBox(height: 10),

            Text('Spawn Results: $results'),

            const SizedBox(height: 10),

            const Text(
              'API Users:',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            Expanded(
              child: ListView.builder(
                itemCount: users.length,

                itemBuilder: (context, index) {
                  final user = users[index];

                  return ListTile(
                    title: Text(user['name']),
                    subtitle: Text(user['email']),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
