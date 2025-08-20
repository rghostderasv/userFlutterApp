// pages/users_page.dart
import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'login_page.dart';

class UsersPage extends StatefulWidget {
  const UsersPage({super.key});

  @override
  State<UsersPage> createState() => _UsersPageState();
}

class _UsersPageState extends State<UsersPage> {
  final ApiService _api = ApiService();
  List<dynamic> _users = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  // Carga los usuarios de la API
  Future<void> _loadUsers() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final data = await _api.getUsers();
      setState(() {
        _users = data;
      });
    } catch (e) {
      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // Cierra la sesión del usuario
  Future<void> _handleLogout() async {
    await _api.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (_) => false,
    );
  }

  // Abre el diálogo para crear un usuario
  Future<void> _handleCreateUser() async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => const _UserFormDialog(mode: _FormMode.create),
    );
    if (result == null) return;

    try {
      await _api.createUser(
        nombre: result['nombre'],
        usuario: result['usuario'],
        email: result['email'],
        password: result['password'],
      );
      if (!mounted) return;
      _showSnackBar('Usuario creado exitosamente');
      await _loadUsers();
    } catch (e) {
      if (!mounted) return;
      _showSnackBar('Error: ${e.toString().replaceFirst('Exception: ', '')}');
    }
  }

  // Abre el diálogo para editar un usuario
  Future<void> _handleEditUser(Map<String, dynamic> user) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _UserFormDialog(mode: _FormMode.edit, initial: user),
    );
    if (result == null) return;

    try {
      await _api.updateUser(
        id: user['id'] as int,
        nombre: result['nombre'],
        email: result['email'],
      );
      if (!mounted) return;
      _showSnackBar('Usuario actualizado exitosamente');
      await _loadUsers();
    } catch (e) {
      if (!mounted) return;
      _showSnackBar('Error: ${e.toString().replaceFirst('Exception: ', '')}');
    }
  }

  // Muestra un diálogo de confirmación y elimina el usuario si se confirma
  Future<void> _handleDeleteUser(int id) async {
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Eliminar usuario'),
        content: const Text(
          '¿Estás seguro de que deseas eliminar a este usuario?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    try {
      await _api.deleteUser(id);
      if (!mounted) return;
      _showSnackBar('Usuario eliminado exitosamente');
      await _loadUsers();
    } catch (e) {
      if (!mounted) return;
      _showSnackBar('Error: ${e.toString().replaceFirst('Exception: ', '')}');
    }
  }

  // Un método auxiliar para mostrar un SnackBar
  void _showSnackBar(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Usuarios'),
        actions: [
          IconButton(
            onPressed: _handleLogout,
            icon: const Icon(Icons.logout),
            tooltip: 'Cerrar sesión',
          ),
        ],
      ),
      body: _buildBody(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _handleCreateUser,
        icon: const Icon(Icons.add),
        label: const Text('Nuevo Usuario'),
      ),
    );
  }

  // Un widget auxiliar para construir el cuerpo de la página
  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    } else if (_errorMessage != null) {
      return Center(child: Text('$_errorMessage'));
    } else if (_users.isEmpty) {
      return const Center(child: Text('No hay usuarios registrados.'));
    } else {
      return RefreshIndicator(
        onRefresh: _loadUsers,
        child: ListView.separated(
          itemCount: _users.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (_, i) {
            final user = _users[i] as Map<String, dynamic>;
            return ListTile(
              title: Text(user['nombre']?.toString() ?? ''),
              subtitle: Text('${user['usuario']} • ${user['email']}'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.edit),
                    onPressed: () => _handleEditUser(user),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete),
                    onPressed: () => _handleDeleteUser(user['id'] as int),
                    color: Colors.red, // Un color que resalta
                  ),
                ],
              ),
            );
          },
        ),
      );
    }
  }
}

/// Clases para el formulario de diálogo (sin cambios importantes)
enum _FormMode { create, edit }

class _UserFormDialog extends StatefulWidget {
  const _UserFormDialog({required this.mode, this.initial});
  final _FormMode mode;
  final Map<String, dynamic>? initial;

  @override
  State<_UserFormDialog> createState() => _UserFormDialogState();
}

class _UserFormDialogState extends State<_UserFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _usuario = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void initState() {
    super.initState();
    final init = widget.initial;
    if (widget.mode == _FormMode.edit && init != null) {
      _nombre.text = init['nombre']?.toString() ?? '';
      _email.text = init['email']?.toString() ?? '';
    }
  }

  @override
  void dispose() {
    _nombre.dispose();
    _usuario.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    if (widget.mode == _FormMode.create) {
      Navigator.pop(context, {
        'nombre': _nombre.text.trim(),
        'usuario': _usuario.text.trim(),
        'email': _email.text.trim(),
        'password': _password.text.trim(),
      });
    } else {
      Navigator.pop(context, {
        'nombre': _nombre.text.trim(),
        'email': _email.text.trim(),
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isCreate = widget.mode == _FormMode.create;
    return AlertDialog(
      title: Text(isCreate ? 'Nuevo usuario' : 'Editar usuario'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nombre,
                decoration: const InputDecoration(labelText: 'Nombre'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Requerido' : null,
              ),
              if (isCreate)
                TextFormField(
                  controller: _usuario,
                  decoration: const InputDecoration(labelText: 'Usuario'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Requerido' : null,
                ),
              TextFormField(
                controller: _email,
                decoration: const InputDecoration(labelText: 'Email'),
                keyboardType: TextInputType.emailAddress,
                validator: (v) =>
                    (v == null || !v.contains('@')) ? 'Email inválido' : null,
              ),
              if (isCreate)
                TextFormField(
                  controller: _password,
                  decoration: const InputDecoration(labelText: 'Password'),
                  obscureText: true,
                  validator: (v) => (v == null || v.length < 4)
                      ? 'Mínimo 4 caracteres'
                      : null,
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(isCreate ? 'Crear' : 'Guardar'),
        ),
      ],
    );
  }
}
