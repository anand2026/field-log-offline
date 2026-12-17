import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'data/local.dart';
import 'domain/visits.dart';
import 'presentation/log_controller.dart';
import 'presentation/screens.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const FieldLog());
}

class FieldLog extends StatefulWidget {
  const FieldLog({super.key});
  @override
  State<FieldLog> createState() => _FieldLogState();
}

class _FieldLogState extends State<FieldLog> with WidgetsBindingObserver {
  LogController? log;
  bool error = false;
  final connectivity = Connectivity();
  StreamSubscription<List<ConnectivityResult>>? subscription;
  Timer? midnight;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    start();
  }

  Future<void> start() async {
    setState(() => error = false);
    try {
      final db = await openLog(databaseFactory, 'field_log.db');
      if (!mounted) return;
      final store = SqlVisits(db);
      final endpoint = LocalEndpoint(db);
      setState(
        () => log = LogController(
          store,
          SyncVisits(store, endpoint),
          (v) => endpoint.online = v,
        ),
      );
      subscription = connectivity.onConnectivityChanged.listen(
        update,
        onError: (_) => check(),
      );
      resume();
    } catch (_) {
      if (mounted) setState(() => error = true);
    }
  }

  void update(List<ConnectivityResult> results) {
    if (mounted) log?.network(results.any((r) => r != ConnectivityResult.none));
  }

  Future<void> check() async {
    try {
      update(await connectivity.checkConnectivity());
    } catch (_) {
      if (mounted) log?.network(false);
    }
  }

  void resume() {
    log?.refresh();
    check();
    midnight?.cancel();
    final now = DateTime.now();
    midnight = Timer(
      DateTime(now.year, now.month, now.day + 1).difference(now),
      resume,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && log != null) resume();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    midnight?.cancel();
    subscription?.cancel();
    log?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Field Log',
    theme: logTheme,
    home: error
        ? Scaffold(
            body: Center(
              child: TextButton(
                onPressed: start,
                child: const Text('Could not open visit log. Try again'),
              ),
            ),
          )
        : log == null
        ? const Scaffold(body: Center(child: CircularProgressIndicator()))
        : Today(log!),
  );
}
