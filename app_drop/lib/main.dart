import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'firebase_options.dart';
import 'models/vault_app.dart';
import 'screens/library_screen.dart';
import 'screens/updates_settings_screen.dart';
import 'screens/upload_screen.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const AppVaultApp());
}

class AppVaultApp extends StatefulWidget {
  const AppVaultApp({super.key});

  @override
  State<AppVaultApp> createState() => _AppVaultAppState();
}

class _AppVaultAppState extends State<AppVaultApp> {
  final VaultStoreController _controller = VaultStoreController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return MaterialApp(
          title: 'AppVault',
          debugShowCheckedModeBanner: false,
          theme: AppVaultTheme.light,
          darkTheme: AppVaultTheme.dark,
          themeMode: _controller.themeMode,
          home: AppVaultShell(controller: _controller),
        );
      },
    );
  }
}

class AppVaultShell extends StatefulWidget {
  const AppVaultShell({super.key, required this.controller});

  final VaultStoreController controller;

  @override
  State<AppVaultShell> createState() => _AppVaultShellState();
}

class _AppVaultShellState extends State<AppVaultShell> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final pages = [
      LibraryScreen(
        controller: widget.controller,
        onNavigateToUpload: () => setState(() => _selectedIndex = 1),
      ),
      UploadScreen(
        controller: widget.controller,
        onPublished: () => setState(() => _selectedIndex = 0),
      ),
      UpdatesSettingsScreen(controller: widget.controller),
    ];

    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: pages),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: cs.surfaceContainerLowest,
          border: Border(top: BorderSide(color: cs.outlineVariant)),
        ),
        child: SafeArea(
          top: false,
          child: NavigationBar(
            selectedIndex: _selectedIndex,
            backgroundColor: cs.surfaceContainerLowest,
            indicatorColor: cs.surfaceContainerHigh,
            elevation: 0,
            height: 68,
            onDestinationSelected: (idx) => setState(() => _selectedIndex = idx),
            destinations: [
              NavigationDestination(
                icon: Icon(Icons.apps_rounded, color: cs.onSurfaceVariant),
                selectedIcon: Icon(Icons.apps_rounded, color: cs.primary),
                label: 'Library',
              ),
              NavigationDestination(
                icon: Icon(Icons.upload_file_rounded, color: cs.onSurfaceVariant),
                selectedIcon: Icon(Icons.upload_file_rounded, color: cs.primary),
                label: 'Upload',
              ),
              NavigationDestination(
                icon: Badge(
                  isLabelVisible: widget.controller.updatesCount > 0,
                  label: Text('${widget.controller.updatesCount}'),
                  backgroundColor: cs.secondary,
                  textColor: cs.onSecondary,
                  child: Icon(
                    Icons.system_update_rounded,
                    color: cs.onSurfaceVariant,
                  ),
                ),
                selectedIcon: Badge(
                  isLabelVisible: widget.controller.updatesCount > 0,
                  label: Text('${widget.controller.updatesCount}'),
                  backgroundColor: cs.secondary,
                  textColor: cs.onSecondary,
                  child: Icon(Icons.system_update_rounded, color: cs.primary),
                ),
                label: 'Updates',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
