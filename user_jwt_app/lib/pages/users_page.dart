import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'login_page.dart';

class UsersPage extends StatefulWidget {
  const UsersPage({super.key});
  @override
  State<UsersPage> createState() => _UsersPageState();
}

class _UsersPageState extends State<UsersPage> {
  final _api = ApiService();
  List<dynamic> _users = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final data = await _api.getUsers();
      setState(() { _users = data; });
    } catch (e) {
      setState(() { _error = e.toString(); });
    } finally {
      if (mounted) setState(() { _loading = false; });
    }
  }

  Future<void> _logout() async {
    await _api.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (_) => false,
    );
  }

  Future<void> _createUser() async {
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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Usuario creado exitosamente')),
      );
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  Future<void> _editUser(Map<String, dynamic> user) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _UserFormDialog(mode: _FormMode.edit, initial: user),
    );
    if (result == null) return;
    try {
      await _api.updateUser(
        id: user['id'] as int,
        nombre: result['nombre'],
        email : result['email'],
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Usuario actualizado')),
      );
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  Future<void> _deleteUser(int id) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Eliminar usuario'),
        content: const Text('¿Seguro que deseas eliminar este usuario?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Eliminar')),
        ],
      ),
    );
    if (ok != true) return;

    try {
      await _api.deleteUser(id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Usuario eliminado')),
      );
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final body = _loading
        ? const Center(child: CircularProgressIndicator())
        : _error != null
            ? Center(child: Text(_error!))
            : RefreshIndicator(
                onRefresh: _load,
                child: _users.isEmpty
                    ? const ListTile(title: Text('Sin usuarios'))
                    : ListView.separated(
                        itemCount: _users.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (_, i) {
                          final u = _users[i] as Map<String, dynamic>;
                          return ListTile(
                            title: Text(u['nombre']?.toString() ?? ''),
                            subtitle: Text('${u['usuario']} • ${u['email']}'),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(icon: const Icon(Icons.edit), onPressed: () => _editUser(u)),
                                IconButton(icon: const Icon(Icons.delete), onPressed: () => _deleteUser(u['id'] as int)),
                              ],
                            ),
                          );
                        },
                      ),
              );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Usuarios'),
        actions: [ IconButton(onPressed: _logout, icon: const Icon(Icons.logout)) ],
      ),
      body: body,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createUser,
        icon: const Icon(Icons.add),
        label: const Text('Nuevo'),
      ),
    );
  }
}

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
                validator: (v) => (v==null || v.trim().isEmpty) ? 'Requerido' : null,
              ),
              if (isCreate)
                TextFormField(
                  controller: _usuario,
                  decoration: const InputDecoration(labelText: 'Usuario'),
                  validator: (v) => (v==null || v.trim().isEmpty) ? 'Requerido' : null,
                ),
              TextFormField(
                controller: _email,
                decoration: const InputDecoration(labelText: 'Email'),
                keyboardType: TextInputType.emailAddress,
                validator: (v) => (v==null || !v.contains('@')) ? 'Email inválido' : null,
              ),
              if (isCreate)
                TextFormField(
                  controller: _password,
                  decoration: const InputDecoration(labelText: 'Password'),
                  obscureText: true,
                  validator: (v) => (v==null || v.length < 4) ? 'Mínimo 4 caracteres' : null,
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(onPressed: _submit, child: Text(isCreate ? 'Crear' : 'Guardar')),
      ],
    );
  }
}
