// pages/login_page.dart
import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'users_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  // Inicializamos los controladores de texto
  final TextEditingController _userCtrl = TextEditingController();
  final TextEditingController _passCtrl = TextEditingController();
  final ApiService _api = ApiService();

  // Variables de estado
  bool _isLoading = false;
  String? _errorMessage;

  // Lógica de inicio de sesión
  Future<void> _handleLogin() async {
    // 1. Establecemos el estado de carga y limpiamos el error
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // 2. Intentamos el login
      await _api.login(_userCtrl.text.trim(), _passCtrl.text.trim());

      // 3. Si el widget sigue montado, navegamos a la siguiente página
      if (mounted) {
        Navigator.of(
          context,
        ).pushReplacement(MaterialPageRoute(builder: (_) => const UsersPage()));
      }
    } catch (e) {
      // 4. Si hay un error, actualizamos el mensaje de error
      if (mounted) {
        setState(() {
          // Eliminamos la parte "Exception: " del mensaje
          _errorMessage = e.toString().replaceFirst('Exception: ', '');
        });
      }
    } finally {
      // 5. Siempre detenemos el indicador de carga, incluso si hubo un error
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Iniciar Sesión'),
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Campo de usuario/correo
            TextField(
              controller: _userCtrl,
              decoration: const InputDecoration(
                labelText: 'Usuario o Correo Electrónico',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            // Campo de contraseña
            TextField(
              controller: _passCtrl,
              decoration: const InputDecoration(
                labelText: 'Contraseña',
                border: OutlineInputBorder(),
              ),
              obscureText: true,
            ),
            const SizedBox(height: 24),
            // Mensaje de error, si existe
            if (_errorMessage != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(
                  _errorMessage!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                  textAlign: TextAlign.center,
                ),
              ),
            // Botón de inicio de sesión
            ElevatedButton(
              onPressed: _isLoading ? null : _handleLogin,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: _isLoading
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text(
                      'Iniciar sesión',
                      style: TextStyle(fontSize: 18),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
