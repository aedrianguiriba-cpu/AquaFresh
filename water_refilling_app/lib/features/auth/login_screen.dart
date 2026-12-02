import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/providers/app_provider.dart';
import '../admin/admin_home.dart';
import '../rider/rider_home.dart';

const _kBlue = Color(0xFF1565C0);
const _kBlueDark = Color(0xFF0D47A1);

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _userCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _obscure = true;
  bool _loading = false;
  bool _rememberMe = false;
  String? _errorMsg;

  @override
  void dispose() {
    _userCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _errorMsg = null;
    });
    final user = await context
        .read<AppProvider>()
        .login(_userCtrl.text.trim(), _passCtrl.text);
    if (!mounted) return;
    setState(() => _loading = false);
    if (user == null) {
      setState(() => _errorMsg = 'Invalid username or password.');
      return;
    }
    if (_rememberMe && user.id != null) {
      await context.read<AppProvider>().saveSession(user.id!);
    }
    if (!mounted) return;
    final Widget home = user.role == UserRole.rider
        ? RiderHome(riderId: user.riderId ?? 0)
        : const AdminHome();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => home),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final whiteHeight = size.height * 0.58;

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // ── Blue gradient background ─────────────────────────────
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [_kBlue, _kBlueDark],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),

          // ── Decorative bubbles ───────────────────────────────────
          _Bubble(size: size.width * 0.22, top: -size.width * 0.08,
              right: size.width * 0.04, opacity: 0.14),
          _Bubble(size: size.width * 0.14, top: size.height * 0.04,
              right: size.width * 0.20, opacity: 0.10),
          _Bubble(size: size.width * 0.07, top: size.height * 0.10,
              left: size.width * 0.08, opacity: 0.11),
          _Bubble(size: size.width * 0.05, top: size.height * 0.06,
              left: size.width * 0.28, opacity: 0.14),
          _Bubble(size: size.width * 0.04, top: size.height * 0.18,
              right: size.width * 0.08, opacity: 0.17),
          _Bubble(size: size.width * 0.11, top: size.height * 0.22,
              left: -size.width * 0.03, opacity: 0.10),
          _Bubble(size: size.width * 0.06, top: size.height * 0.30,
              left: size.width * 0.45, opacity: 0.09),

          // ── "Welcome Back" title ─────────────────────────────────
          Positioned(
            top: size.height * 0.20,
            left: 0,
            right: 0,
            child: const Column(
              children: [
                Text(
                  'Welcome Back',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 38,
                    fontWeight: FontWeight.bold,
                    letterSpacing: -0.5,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Sign in to your account',
                  style: TextStyle(color: Colors.white70, fontSize: 15),
                ),
              ],
            ),
          ),

          // ── White wave card ──────────────────────────────────────
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            height: whiteHeight,
            child: ClipPath(
              clipper: _WaveClipper(),
              child: Container(
                color: Colors.white,
                alignment: Alignment.topCenter,
                child: SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(28, 64, 28, 28),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Username field
                            _WaterField(
                              controller: _userCtrl,
                              hint: 'Username',
                              icon: Icons.person_outline_rounded,
                              textInputAction: TextInputAction.next,
                              validator: (v) =>
                                  (v == null || v.trim().isEmpty)
                                      ? 'Enter username'
                                      : null,
                            ),
                            const SizedBox(height: 16),

                            // Password field
                            _WaterField(
                              controller: _passCtrl,
                              hint: 'Password',
                              icon: Icons.lock_outline_rounded,
                              obscureText: _obscure,
                              textInputAction: TextInputAction.done,
                              onFieldSubmitted: (_) => _submit(),
                              validator: (v) => (v == null || v.isEmpty)
                                  ? 'Enter password'
                                  : null,
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscure
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                  color: Colors.grey[500],
                                  size: 20,
                                ),
                                onPressed: () =>
                                    setState(() => _obscure = !_obscure),
                              ),
                            ),

                            // Remember me
                            const SizedBox(height: 4),
                            GestureDetector(
                              onTap: () =>
                                  setState(() => _rememberMe = !_rememberMe),
                              child: Row(
                                children: [
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 200),
                                    width: 20,
                                    height: 20,
                                    decoration: BoxDecoration(
                                      color: _rememberMe
                                          ? _kBlue
                                          : Colors.transparent,
                                      border: Border.all(
                                        color: _rememberMe
                                            ? _kBlue
                                            : Colors.grey.shade400,
                                        width: 1.5,
                                      ),
                                      borderRadius: BorderRadius.circular(5),
                                    ),
                                    child: _rememberMe
                                        ? const Icon(Icons.check,
                                            color: Colors.white, size: 14)
                                        : null,
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    'Stay logged in',
                                    style: TextStyle(
                                        fontSize: 13,
                                        color: Colors.grey.shade600),
                                  ),
                                ],
                              ),
                            ),

                            // Error message
                            if (_errorMsg != null) ...[
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 10),
                                decoration: BoxDecoration(
                                  color:
                                      Colors.red.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.error_outline,
                                        color: Colors.red, size: 16),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(_errorMsg!,
                                          style: const TextStyle(
                                              color: Colors.red,
                                              fontSize: 12)),
                                    ),
                                  ],
                                ),
                              ),
                            ],

                            const SizedBox(height: 26),

                            // Log in button
                            _WaveButton(
                              onPressed: _loading ? null : _submit,
                              loading: _loading,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Wave clipper ──────────────────────────────────────────────────────────────

class _WaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.moveTo(0, 50);
    path.cubicTo(
      size.width * 0.22, 10,
      size.width * 0.55, 70,
      size.width * 0.78, 32,
    );
    path.cubicTo(
      size.width * 0.90, 16,
      size.width * 0.96, 22,
      size.width, 20,
    );
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(_WaveClipper old) => false;
}

// ── Decorative bubble ─────────────────────────────────────────────────────────

class _Bubble extends StatelessWidget {
  final double size;
  final double? top;
  final double? left;
  final double? right;
  final double opacity;

  const _Bubble({
    required this.size,
    this.top,
    this.left,
    this.right,
    required this.opacity,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: top,
      left: left,
      right: right,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: opacity),
        ),
      ),
    );
  }
}

// ── Input field ───────────────────────────────────────────────────────────────

class _WaterField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final bool obscureText;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onFieldSubmitted;
  final FormFieldValidator<String>? validator;
  final Widget? suffixIcon;

  const _WaterField({
    required this.controller,
    required this.hint,
    required this.icon,
    this.obscureText = false,
    this.textInputAction,
    this.onFieldSubmitted,
    this.validator,
    this.suffixIcon,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      textInputAction: textInputAction,
      onFieldSubmitted: onFieldSubmitted,
      validator: validator,
      style: const TextStyle(fontSize: 14, color: Color(0xFF1A1A2E)),
      decoration: InputDecoration(
        labelText: hint,
        labelStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
        floatingLabelStyle: const TextStyle(
          color: _kBlue,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
        floatingLabelBehavior: FloatingLabelBehavior.auto,
        prefixIcon: Icon(icon, color: _kBlue, size: 20),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: const Color(0xFFF0F7FF),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
              BorderSide(color: Colors.blue.withValues(alpha: 0.15)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _kBlue, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.red),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.red, width: 1.5),
        ),
      ),
    );
  }
}

// ── Wave login button ─────────────────────────────────────────────────────────

class _WaveButton extends StatefulWidget {
  final VoidCallback? onPressed;
  final bool loading;

  const _WaveButton({required this.onPressed, required this.loading});

  @override
  State<_WaveButton> createState() => _WaveButtonState();
}

class _WaveButtonState extends State<_WaveButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 50,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (context, child) => CustomPaint(
            painter: _WavePainter(phase: _ctrl.value * 2 * math.pi),
            child: child,
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: widget.onPressed,
              splashColor: Colors.white24,
              highlightColor: Colors.white10,
              child: Center(
                child: widget.loading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                    : const Text(
                        'Log in',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  final double phase;

  _WavePainter({required this.phase});

  @override
  void paint(Canvas canvas, Size size) {
    // Dark blue background
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = _kBlueDark,
    );

    final paint = Paint()
      ..color = _kBlue
      ..style = PaintingStyle.fill;

    const amplitude = 4.0;
    final waveBase = size.height * 0.42;

    final path = Path()..moveTo(0, size.height);
    path.lineTo(0, waveBase);

    for (double x = 0; x <= size.width; x++) {
      final y = waveBase +
          amplitude *
              math.sin((x / size.width * 2 * math.pi * 2) + phase);
      path.lineTo(x, y);
    }

    path.lineTo(size.width, size.height);
    path.close();
    canvas.drawPath(path, paint);

    // Second wave — lighter, offset phase
    final paint2 = Paint()
      ..color = const Color(0xFF1E88E5).withValues(alpha: 0.6)
      ..style = PaintingStyle.fill;

    final path2 = Path()..moveTo(0, size.height);
    path2.lineTo(0, waveBase + 3);

    for (double x = 0; x <= size.width; x++) {
      final y = waveBase +
          3 +
          amplitude *
              math.sin((x / size.width * 2 * math.pi * 2) + phase + math.pi * 0.6);
      path2.lineTo(x, y);
    }

    path2.lineTo(size.width, size.height);
    path2.close();
    canvas.drawPath(path2, paint2);
  }

  @override
  bool shouldRepaint(_WavePainter old) => old.phase != phase;
}
