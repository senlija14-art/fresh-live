import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_theme.dart';
import '../../widgets/common_widgets.dart';

class VerifyOtpScreen extends StatefulWidget {
  const VerifyOtpScreen({
    super.key,
    required this.destination,
    required this.isPhone,
  });

  final String destination;
  final bool isPhone;

  @override
  State<VerifyOtpScreen> createState() => _VerifyOtpScreenState();
}

class _VerifyOtpScreenState extends State<VerifyOtpScreen> {
  final _otpController = TextEditingController();
  bool _loading = false;
  bool _resending = false;

  @override
  void dispose() {
    _otpController.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    final token = _otpController.text.trim();
    if (token.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('সঠিক OTP কোড লিখো')),
      );
      return;
    }

    setState(() => _loading = true);
    try {
      await Supabase.instance.client.auth.verifyOTP(
        type: widget.isPhone ? OtpType.sms : OtpType.email,
        token: token,
        email: widget.isPhone ? null : widget.destination.trim(),
        phone: widget.isPhone ? widget.destination.trim() : null,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('যাচাই সফল হয়েছে')),
      );
      Navigator.of(context).pop(true);
    } on AuthException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('OTP যাচাই করা যায়নি। আবার চেষ্টা করো।')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resend() async {
    setState(() => _resending = true);
    try {
      await Supabase.instance.client.auth.resend(
        type: widget.isPhone ? OtpType.sms : OtpType.signup,
        email: widget.isPhone ? null : widget.destination.trim(),
        phone: widget.isPhone ? widget.destination.trim() : null,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('নতুন OTP পাঠানো হয়েছে')),
      );
    } on AuthException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('OTP পাঠানো যায়নি। পরে আবার চেষ্টা করো।')),
      );
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('অ্যাকাউন্ট যাচাই')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(
                    Icons.mark_email_read_outlined,
                    size: 76,
                    color: AppColors.purple,
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'OTP কোড লিখো',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.deepPurple,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '${widget.isPhone ? 'ফোন নম্বর' : 'ইমেইল'} ${widget.destination} এ পাঠানো কোডটি লিখো।',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.mutedText),
                  ),
                  const SizedBox(height: 28),
                  TextField(
                    controller: _otpController,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    maxLength: 8,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 8,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'OTP কোড',
                      counterText: '',
                      prefixIcon: Icon(Icons.password_outlined),
                    ),
                    onSubmitted: (_) => _verify(),
                  ),
                  const SizedBox(height: 20),
                  AppButton(
                    label: 'যাচাই করো',
                    icon: Icons.verified_outlined,
                    isLoading: _loading,
                    onPressed: _verify,
                  ),
                  const SizedBox(height: 10),
                  TextButton(
                    onPressed: _resending || _loading ? null : _resend,
                    child: Text(
                      _resending ? 'পাঠানো হচ্ছে...' : 'আবার OTP পাঠাও',
                      style: const TextStyle(
                        color: AppColors.purple,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
