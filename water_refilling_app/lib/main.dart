import 'dart:io';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'core/providers/app_provider.dart';
import 'core/models/user_model.dart';
import 'shared/theme/app_theme.dart';
import 'features/auth/splash_screen.dart';
import 'features/auth/login_screen.dart';
import 'features/admin/admin_home.dart';
import 'features/rider/rider_home.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  if (Platform.isWindows || Platform.isLinux) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  runApp(
    ChangeNotifierProvider(
      create: (_) => AppProvider(),
      child: const AquaFreshApp(),
    ),
  );
}

class AquaFreshApp extends StatelessWidget {
  const AquaFreshApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AquaFresh',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.theme,
      scrollBehavior: _AppScrollBehavior(),
      home: const _Bootstrapper(),
    );
  }
}

// Allows click-and-drag scrolling (and thus pull-to-refresh) with a mouse —
// needed since this app also runs on Windows/desktop, where a mouse is the
// primary pointer and drag-to-scroll isn't enabled by default.
class _AppScrollBehavior extends MaterialScrollBehavior {
  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.stylus,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.unknown,
      };
}

class _Bootstrapper extends StatefulWidget {
  const _Bootstrapper();

  @override
  State<_Bootstrapper> createState() => _BootstrapperState();
}

class _BootstrapperState extends State<_Bootstrapper> {
  bool _splashDone = false;
  String? _error;
  UserModel? _autoUser;

  Future<void> _load() async {
    final provider = context.read<AppProvider>();
    await provider.loadAll().timeout(const Duration(seconds: 15));
    final autoUser = await provider.tryAutoLogin();
    if (mounted) _autoUser = autoUser;
  }

  void _onSplashDone() {
    if (mounted) setState(() => _splashDone = true);
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, color: AppTheme.danger, size: 48),
                const SizedBox(height: 16),
                const Text('Failed to start',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text(_error!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.grey)),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () => setState(() {
                    _error = null;
                    _splashDone = false;
                  }),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (!_splashDone) {
      return SplashScreen(
        onLoad: () async {
          try {
            await _load();
          } catch (e, stack) {
            if (mounted) setState(() => _error = '$e\n\n$stack');
          }
        },
        onDone: _onSplashDone,
      );
    }

    if (_autoUser != null) {
      return _autoUser!.role == UserRole.rider
          ? RiderHome(riderId: _autoUser!.riderId ?? 0)
          : const AdminHome();
    }

    return const LoginScreen();
  }
}
