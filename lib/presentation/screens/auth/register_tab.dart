import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../data/repositories/user_repository.dart';
import '../../providers/auth_provider.dart';
import '../home_screen.dart';

class RegisterTab extends StatefulWidget {
  const RegisterTab({super.key});

  @override
  State<RegisterTab> createState() => _RegisterTabState();
}

class _RegisterTabState extends State<RegisterTab> {
  final _formKey = GlobalKey<FormState>();
  final _userCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _obscurePass = true;
  bool _obscureConfirm = true;
  bool _loading = false;

  // Real-time username availability
  bool? _usernameAvailable; // null = not checked yet
  String _checkedUsername = '';

  @override
  void dispose() {
    _userCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _checkUsername(String value) async {
    final trimmed = value.trim();
    if (trimmed == _checkedUsername) return;
    _checkedUsername = trimmed;
    if (trimmed.length < 3) {
      setState(() => _usernameAvailable = null);
      return;
    }
    final exists = await UserRepository().usernameExists(trimmed);
    if (!mounted || _checkedUsername != trimmed) return;
    setState(() => _usernameAvailable = !exists);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_usernameAvailable != true) {
      _showSnack('Username already taken');
      return;
    }
    setState(() => _loading = true);

    final username = _userCtrl.text.trim();
    final hash = UserRepository.hashPassword(_passCtrl.text);
    final repo = UserRepository();

    try {
      final userId = await repo.createUser(username, hash);
      await repo.initUserStageProgress(userId);

      final user = await repo.getUserByUsername(username);
      if (!mounted) return;
      if (user == null) throw Exception('User not found after creation');

      await context.read<AuthProvider>().login(user);
      if (!mounted) return;

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const HomeScreen()),
        (_) => false,
      );
    } catch (_) {
      if (!mounted) return;
      _showSnack('Username already taken');
      setState(() => _loading = false);
    }
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 16),
            // ── Username field with availability indicator
            TextFormField(
              controller: _userCtrl,
              decoration: InputDecoration(
                labelText: 'Username',
                prefixIcon: const Icon(Icons.person_outline),
                suffixIcon: _availabilityIcon(),
              ),
              textInputAction: TextInputAction.next,
              onChanged: _checkUsername,
              validator: (v) {
                final s = v?.trim() ?? '';
                if (s.isEmpty) return 'Enter a username';
                if (s.length < 3) return 'At least 3 characters';
                if (s.length > 20) return 'At most 20 characters';
                if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(s)) {
                  return 'Letters, numbers and _ only';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            // ── Password
            TextFormField(
              controller: _passCtrl,
              obscureText: _obscurePass,
              decoration: InputDecoration(
                labelText: 'Password',
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  icon: Icon(_obscurePass
                      ? Icons.visibility_off
                      : Icons.visibility),
                  onPressed: () =>
                      setState(() => _obscurePass = !_obscurePass),
                ),
              ),
              textInputAction: TextInputAction.next,
              validator: (v) {
                if (v == null || v.isEmpty) return 'Enter a password';
                if (v.length < 6) return 'At least 6 characters';
                return null;
              },
            ),
            const SizedBox(height: 16),
            // ── Confirm password
            TextFormField(
              controller: _confirmCtrl,
              obscureText: _obscureConfirm,
              decoration: InputDecoration(
                labelText: 'Confirm Password',
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  icon: Icon(_obscureConfirm
                      ? Icons.visibility_off
                      : Icons.visibility),
                  onPressed: () =>
                      setState(() => _obscureConfirm = !_obscureConfirm),
                ),
              ),
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
              validator: (v) {
                if (v != _passCtrl.text) return 'Passwords do not match';
                return null;
              },
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: _loading ? null : _submit,
              style: ElevatedButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: _loading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('CREATE ACCOUNT',
                      style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  Widget? _availabilityIcon() {
    if (_usernameAvailable == null) return null;
    if (_usernameAvailable!) {
      return const Icon(Icons.check_circle, color: Colors.green);
    }
    return Tooltip(
      message: 'Username taken',
      child: const Icon(Icons.cancel, color: Colors.red),
    );
  }
}
