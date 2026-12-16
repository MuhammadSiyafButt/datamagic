import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:datamagic_lite/data/app_state.dart';
import 'package:datamagic_lite/data/auth_service.dart';
import 'package:datamagic_lite/data/preferences_service.dart';
import 'package:datamagic_lite/screens/register_screen.dart';
import 'package:datamagic_lite/screens/home_screen.dart';
import 'package:datamagic_lite/theme/app_style.dart';
import 'package:datamagic_lite/widgets/app_text_button.dart';
import 'package:datamagic_lite/widgets/app_text_field.dart';
import 'package:datamagic_lite/widgets/logo_mark.dart';
import 'package:datamagic_lite/widgets/primary_button.dart';

/// Login page for DataMagic Lite.
///
/// Authenticates with Firebase Authentication (email + password). After a
/// successful login the user's display name is saved to SharedPreferences and
/// the app navigates to HomeScreen. New users are sent to RegisterScreen.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static const double _headerHeight = 290;

  bool _obscurePassword = true;
  bool _isAuthenticating = false;

  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  final _formKey = GlobalKey<FormState>();

  AuthService get _auth => AppProvider.of(context).auth;
  PreferencesService get _prefs => AppProvider.of(context).prefs;

  String? _validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your email address';
    }
    final emailRegExp = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!emailRegExp.hasMatch(value.trim())) {
      return 'Please enter a valid email address';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter your password';
    }
    return null;
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isAuthenticating = true);
    try {
      await _auth.signIn(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
      // Persist the display name across restarts.
      final profile = await _auth.currentProfile();
      if (profile != null && mounted) {
        await _prefs.saveDisplayName(profile.name);
      }
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const HomeScreen()),
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message ?? 'Login failed'),
          backgroundColor: kErrorColor,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Login failed: $e'),
          backgroundColor: kErrorColor,
        ),
      );
    } finally {
      if (mounted) setState(() => _isAuthenticating = false);
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: kInkColor,
        body: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: Column(
                children: [
                  _buildHeader(),
                  _buildSheet(
                    math.max(0.0, constraints.maxHeight - _headerHeight),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      height: _headerHeight,
      width: double.infinity,
      decoration: const BoxDecoration(gradient: kInkGradient),
      child: Stack(
        children: [
          Positioned(
            right: 24,
            bottom: 52,
            width: 150,
            height: 120,
            child: BarsPattern(color: Colors.white.withValues(alpha: 0.07)),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(28, 0, 28, 52),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const LogoMark(size: 60),
                  const SizedBox(height: 20),
                  Text(
                    'DataMagic Lite',
                    style: kDisplayStyle.copyWith(color: Colors.white),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Upload a spreadsheet. Get charts and answers.',
                    style: kBodyStyle.copyWith(
                      color: Colors.white.withValues(alpha: 0.72),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSheet(double minHeight) {
    return Container(
      width: double.infinity,
      constraints: BoxConstraints(minHeight: minHeight),
      padding: const EdgeInsets.fromLTRB(24, 30, 24, 28),
      decoration: const BoxDecoration(
        color: kBackgroundColor,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Welcome back', style: kHeadingStyle),
            const SizedBox(height: 4),
            const Text(
              'Log in to see your datasets.',
              style: kCaptionStyle,
            ),
            const SizedBox(height: 26),

            AppTextField(
              controller: _emailController,
              label: 'Email',
              hint: 'you@example.com',
              prefix: Icons.mail_outline_rounded,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              validator: _validateEmail,
            ),
            const SizedBox(height: kSpacingMedium),

            AppTextField(
              controller: _passwordController,
              label: 'Password',
              prefix: Icons.lock_outline_rounded,
              obscure: _obscurePassword,
              textInputAction: TextInputAction.done,
              suffix: IconButton(
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: 21,
                ),
                color: kTextSecondaryColor,
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
              ),
              validator: _validatePassword,
            ),
            const SizedBox(height: kSpacingSmall),

            Align(
              alignment: Alignment.centerRight,
              child: AppTextButton(
                text: 'Forgot password?',
                onPressed: () {
                  // TODO: show forgot password flow
                },
              ),
            ),
            const SizedBox(height: kSpacingMedium),

            PrimaryButton(
              text: 'Log in',
              onPressed: _isAuthenticating ? null : _handleLogin,
              loading: _isAuthenticating,
            ),
            const SizedBox(height: kSpacingLarge),

            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text("Don't have an account?", style: kCaptionStyle),
                const SizedBox(width: 4),
                AppTextButton(
                  text: 'Sign up',
                  onPressed: _isAuthenticating
                      ? null
                      : () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const RegisterScreen(),
                          ),
                        ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
