import 'package:flutter/material.dart';
import 'services/api_service.dart';
import 'pages/login_page.dart';
import 'pages/users_page.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Users JWT',
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.indigo),
      home: const _StartGate(),
    );
  }
}

class _StartGate extends StatefulWidget {
  const _StartGate();
  @override
  State<_StartGate> createState() => _StartGateState();
}

class _StartGateState extends State<_StartGate> {
  final _api = ApiService();
  late Future<bool> _future;

  @override
  void initState() {
    super.initState();
    _future = _check();
  }

  Future<bool> _check() async {
    final token = await _api.getToken();
    if (token == null) return false;
    try {
      await _api.getUsers(); // valida token
      return true;
    } catch (_) {
      await _api.logout();
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _future,
      builder: (context, snap) {
        if (!snap.hasData) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        return snap.data! ? const UsersPage() : const LoginPage();
      },
    );
  }
}
