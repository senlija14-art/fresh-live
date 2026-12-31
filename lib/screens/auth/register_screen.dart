import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_theme.dart';
import '../../widgets/common_widgets.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _identifier = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  bool _loading = false;
  bool _hidePassword = true;
  bool _hideConfirmPassword = true;

  @override
  void dispose() {
    _name.dispose();
    _identifier.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    final identifier = _identifier.text.trim();

    try {
      final auth = Supabase.instance.client.auth;
      if (identifier.contains('@')) {
        await auth.signUp(
          email: identifier,
          password: _password.text,
          data: {'display_name': _name.text.trim()},
        );
      } else {
        await auth.signUp(
          phone: identifier,
          password: _password.text,
          data: {'display_name': _name.text.trim()},
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            identifier.contains('@')
                ? 'অ্যাকাউন্ট তৈরির অনুরোধ হয়েছে। ইমেইল যাচাই করো।'
                : 'অ্যাকাউন্ট তৈরির অনুরোধ হয়েছে। SMS যাচাই করো।',
          ),
          duration: const Duration(seconds: 5),
        ),
      );
    } on AuthException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('অ্যাকাউন্ট তৈরি হয়নি। আবার চেষ্টা করো।')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('নতুন অ্যাকাউন্ট')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'FRESH LIVE',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.deepPurple,
                        fontSize: 27,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'নতুন অ্যাকাউন্ট তৈরি করো',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.mutedText),
                    ),
                    const SizedBox(height: 28),
                    TextFormField(
                      controller: _name,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'তোমার নাম',
                        prefixIcon: Icon(Icons.badge_outlined),
                      ),
                      validator: (value) =>
                          value == null || value.trim().length < 2
                              ? 'কমপক্ষে ২ অক্ষরের নাম লিখো'
                              : null,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _identifier,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'ইমেইল অথবা ফোন নম্বর',
                        prefixIcon: Icon(Icons.contact_phone_outlined),
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                              ? 'ইমেইল অথবা ফোন নম্বর লিখো'
                              : null,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _password,
                      obscureText: _hidePassword,
                      decoration: InputDecoration(
                        labelText: 'পাসওয়ার্ড',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          onPressed: () =>
                              setState(() => _hidePassword = !_hidePassword),
                          icon: Icon(_hidePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined),
                        ),
                      ),
                      validator: (value) =>
                          value == null || value.length < 6
                              ? 'পাসওয়ার্ড কমপক্ষে ৬ অক্ষরের হতে হবে'
                              : null,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _confirmPassword,
                      obscureText: _hideConfirmPassword,
                      decoration: InputDecoration(
                        labelText: 'পাসওয়ার্ড আবার লিখো',
                        prefixIcon: const Icon(Icons.lock_reset_outlined),
                        suffixIcon: IconButton(
                          onPressed: () => setState(() =>
                              _hideConfirmPassword = !_hideConfirmPassword),
                          icon: Icon(_hideConfirmPassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined),
                        ),
                      ),
                      validator: (value) => value != _password.text
                          ? 'দুটি পাসওয়ার্ড এক নয়'
                          : null,
                    ),
                    const SizedBox(height: 22),
                    AppButton(
                      label: 'অ্যাকাউন্ট তৈরি করো',
                      icon: Icons.person_add_alt_1,
                      isLoading: _loading,
                      onPressed: _register,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'আগে থেকেই অ্যাকাউন্ট থাকলে লগইন স্ক্রিনে ফিরে যাও।',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.mutedText,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
