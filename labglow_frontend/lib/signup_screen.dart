import 'package:flutter/material.dart';
import 'api_service.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _formKey   = GlobalKey<FormState>();
  final _nameCtrl  = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl  = TextEditingController();
  final _api       = ApiService();

  String _selectedRole = 'Student';
  bool   _obscurePass  = true;
  bool   _loading      = false;

  // Clearance levels shown to users
  static const _roleDescriptions = {
    'Student': 'Clearance Level 1 — basic equipment access',
    'Teacher': 'Clearance Level 2 — standard lab access',
    'Faculty': 'Clearance Level 3 — full equipment access',
  };

  void _execRegister() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    final result = await _api.register(
      _nameCtrl.text.trim(),
      _emailCtrl.text.trim(),
      _passCtrl.text,
      _selectedRole,
    );
    setState(() => _loading = false);
    if (!mounted) return;

    if (result == true) {
      _showSnackBar('Account created. Sign in to continue.', isError: false);
      Navigator.pop(context);
    } else {
      _showSnackBar(result as String? ?? 'Registration failed.', isError: true);
    }
  }

  void _showSnackBar(String msg, {required bool isError}) {
    final color = isError ? const Color(0xFFFF6B6B) : const Color(0xFF00E5CC);
    final icon  = isError ? Icons.error_outline : Icons.check_circle_outline;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Row(children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(width: 10),
        Expanded(child: Text(msg, style: const TextStyle(color: Colors.white))),
      ]),
      backgroundColor: const Color(0xFF1A1A2E),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: color, width: 0.5),
      ),
    ));
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFF00E5CC);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Create account'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
        child: Form(
          key: _formKey,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const SizedBox(height: 8),
            const Text('Join LabGlow',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700,
                    color: Colors.white, letterSpacing: -0.6)),
            const SizedBox(height: 6),
            Text('Create your institutional identity',
                style: TextStyle(fontSize: 14, color: Colors.white.withOpacity(0.4))),

            const SizedBox(height: 36),

            // Name
            TextFormField(
              controller: _nameCtrl,
              style: const TextStyle(color: Colors.white),
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Full name',
                prefixIcon: Icon(Icons.person_outline_rounded, size: 20),
              ),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Name is required' : null,
            ),
            const SizedBox(height: 14),

            // Email
            TextFormField(
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'University email',
                prefixIcon: Icon(Icons.mail_outline_rounded, size: 20),
              ),
              validator: (v) {
                if (v == null || v.isEmpty) return 'Email is required';
                if (!v.contains('@') || !v.contains('.')) return 'Enter a valid email';
                return null;
              },
            ),
            const SizedBox(height: 14),

            // Password
            TextFormField(
              controller: _passCtrl,
              obscureText: _obscurePass,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: 'Password',
                prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
                suffixIcon: IconButton(
                  icon: Icon(_obscurePass
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined, size: 20),
                  onPressed: () => setState(() => _obscurePass = !_obscurePass),
                ),
              ),
              validator: (v) {
                if (v == null || v.isEmpty) return 'Password is required';
                if (v.length < 6) return 'Minimum 6 characters';
                return null;
              },
            ),
            const SizedBox(height: 14),

            // Role
            DropdownButtonFormField<String>(
              value: _selectedRole,
              dropdownColor: const Color(0xFF1A1A2E),
              style: const TextStyle(color: Colors.white, fontSize: 15),
              decoration: const InputDecoration(
                labelText: 'Role',
                prefixIcon: Icon(Icons.badge_outlined, size: 20),
              ),
              items: ['Student', 'Teacher', 'Faculty'].map((r) =>
                  DropdownMenuItem(value: r, child: Text(r))).toList(),
              onChanged: (v) => setState(() => _selectedRole = v!),
            ),

            // Clearance level hint
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: accent.withOpacity(0.06),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: accent.withOpacity(0.2), width: 0.5),
              ),
              child: Row(children: [
                const Icon(Icons.shield_outlined, size: 16, color: accent),
                const SizedBox(width: 10),
                Text(_roleDescriptions[_selectedRole]!,
                    style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.6))),
              ]),
            ),

            const SizedBox(height: 32),

            ElevatedButton(
              onPressed: _loading ? null : _execRegister,
              child: _loading
                  ? const SizedBox(height: 20, width: 20,
                  child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2))
                  : const Text('Create account'),
            ),

            const SizedBox(height: 20),

            Center(
              child: TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text('Already have an account? Sign in',
                    style: TextStyle(color: accent.withOpacity(0.8), fontSize: 13)),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}