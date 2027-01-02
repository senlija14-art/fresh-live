
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_theme.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with WidgetsBindingObserver {
  bool _isLoading = false;
  bool _isPhotoLoading = true;

  String? _loginPhotoUrl;
  String? _displayPhotoUrl;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadLoginPhoto();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadLoginPhoto();
    }
  }

  Future<void> _loadLoginPhoto() async {
    if (!mounted) return;

    setState(() {
      _isPhotoLoading = true;
    });

    try {
      final response = await Supabase.instance.client
          .from('app_control_settings')
          .select('setting_value')
          .eq('setting_key', 'login_photo_url')
          .maybeSingle();

      if (!mounted) return;

      final value = response?['setting_value'];

      String? photoUrl;

      if (value is String) {
        photoUrl = value.trim();
      } else if (value is Map) {
        final url = value['url'];
        if (url is String) {
          photoUrl = url.trim();
        }
      }

      if (photoUrl == null || photoUrl.isEmpty) {
        setState(() {
          _loginPhotoUrl = null;
          _displayPhotoUrl = null;
          _isPhotoLoading = false;
        });
        return;
      }

      final uri = Uri.tryParse(photoUrl);

      if (uri == null || !uri.hasScheme) {
        setState(() {
          _loginPhotoUrl = null;
          _displayPhotoUrl = null;
          _isPhotoLoading = false;
        });
        return;
      }

      final refreshedUrl = uri.replace(
        queryParameters: {
          ...uri.queryParameters,
          'fresh_live_refresh':
              DateTime.now().millisecondsSinceEpoch.toString(),
        },
      ).toString();

      setState(() {
        _loginPhotoUrl = photoUrl;
        _displayPhotoUrl = refreshedUrl;
        _isPhotoLoading = false;
      });
    } catch (error) {
      debugPrint('Login photo loading error: $error');

      if (!mounted) return;

      setState(() {
        _loginPhotoUrl = null;
        _displayPhotoUrl = null;
        _isPhotoLoading = false;
      });
    }
  }

  Future<void> _signInWithGoogle() async {
    if (_isLoading) return;

    setState(() => _isLoading = true);

    try {
      await Supabase.instance.client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: 'freshlive://login-callback/',
      );
    } on AuthException catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.message),
          backgroundColor: Colors.red.shade700,
        ),
      );
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Google sign-in failed. Please try again.'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Widget _buildLoginPhoto() {
    return Container(
      width: 116,
      height: 116,
      decoration: BoxDecoration(
        color: AppColors.deepPurple,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(
          color: AppColors.gold,
          width: 2.5,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.deepPurple.withValues(alpha: 0.25),
            blurRadius: 25,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: _isPhotoLoading
          ? const Center(
              child: CircularProgressIndicator(
                color: AppColors.gold,
                strokeWidth: 2,
              ),
            )
          : _displayPhotoUrl != null
              ? Image.network(
                  _displayPhotoUrl!,
                  key: ValueKey(_displayPhotoUrl),
                  fit: BoxFit.cover,
                  width: 116,
                  height: 116,
                  errorBuilder: (context, error, stackTrace) {
                    return _buildDefaultLogo();
                  },
                )
              : _buildDefaultLogo(),
    );
  }

  Widget _buildDefaultLogo() {
    return const Center(
      child: Icon(
        Icons.graphic_eq_rounded,
        color: AppColors.gold,
        size: 62,
      ),
    );
  }

  Widget _buildGoogleIcon() {
    return Container(
      width: 34,
      height: 34,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.8),
          width: 1,
        ),
      ),
      child: const Text(
        'G',
        style: TextStyle(
          color: Color(0xFF4285F4),
          fontSize: 25,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  Widget _buildAppTitle() {
    return ShaderMask(
      shaderCallback: (bounds) {
        return const LinearGradient(
          colors: [
            Color(0xFF5420A8),
            Color(0xFF9B51E0),
            Color(0xFFFFC94A),
            Color(0xFFE6A817),
          ],
          stops: [0.0, 0.38, 0.72, 1.0],
        ).createShader(bounds);
      },
      child: const Text(
        'FRESH LIVE',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: Colors.white,
          fontSize: 32,
          fontWeight: FontWeight.w900,
          letterSpacing: 3,
          shadows: [
            Shadow(
              color: Colors.black12,
              blurRadius: 8,
              offset: Offset(0, 3),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 40),

                  Center(
                    child: _buildLoginPhoto(),
                  ),

                  const SizedBox(height: 30),

                  _buildAppTitle(),

                  const SizedBox(height: 12),

                  const Text(
                    'Welcome to Fresh Live',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.mutedText,
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                  ),

                  const SizedBox(height: 10),

                  const Text(
                    'Connect, chat and enjoy live voice rooms.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.mutedText,
                      fontSize: 14,
                    ),
                  ),

                  const SizedBox(height: 42),

                  SizedBox(
                    height: 58,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _signInWithGoogle,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.deepPurple,
                        foregroundColor: Colors.white,
                        elevation: 6,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(17),
                          side: const BorderSide(
                            color: AppColors.gold,
                            width: 1.5,
                          ),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (_isLoading)
                            const SizedBox(
                              width: 23,
                              height: 23,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          else
                            _buildGoogleIcon(),

                          const SizedBox(width: 13),

                          Text(
                            _isLoading
                                ? 'Connecting...'
                                : 'Continue with Google',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 22),

                  const Text(
                    'Sign in securely with your Google account',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.mutedText,
                      fontSize: 13,
                    ),
                  ),

                  const SizedBox(height: 35),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
