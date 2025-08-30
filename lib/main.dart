import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'plugins/reown/reown_plugin.dart';
import 'package:reown_appkit/reown_appkit.dart'; // for the Address/Connect buttons
import 'pages/wallet_page.dart';
import 'config/rpc_endpoints.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    ChangeNotifierProvider(
      create: (_) => ReownPlugin(),
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Reown 1.6.0 Demo',
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.blue),
      home: const _ReownBootstrap(child: RootTabs()),
    );
  }
}

/// Initializes Reown **with a BuildContext** once, before showing tabs.
class _ReownBootstrap extends StatefulWidget {
  final Widget child;
  const _ReownBootstrap({super.key, required this.child});

  @override
  State<_ReownBootstrap> createState() => _ReownBootstrapState();
}

class _ReownBootstrapState extends State<_ReownBootstrap> {
  bool _inited = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_inited) {
      _inited = true;
      // Init after we have a real context
      Future.microtask(() => context.read<ReownPlugin>().init(context));
    }
  }

  @override
  Widget build(BuildContext context) {
    final ready = context.watch<ReownPlugin>().isReady;
    if (!ready) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    return widget.child;
  }
}

class RootTabs extends StatefulWidget {
  const RootTabs({super.key});
  @override
  State<RootTabs> createState() => _RootTabsState();
}

class _RootTabsState extends State<RootTabs> {
  int _idx = 0;
  final _pages = const [
    HomePage(),
    ProfilePage(),
    SettingsPage(),
    const WalletPage(
      tokenAddress: '0x30C8E35377208ebe1b04f78B3008AAc408F00D1d',
      chainId: 'eip155:11155111', // Sepolia example
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reown Wallet Demo')),
      body: _pages[_idx],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _idx,
        onDestinationSelected: (i) => setState(() => _idx = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.account_balance_wallet_outlined), label: 'Profile'),
          NavigationDestination(icon: Icon(Icons.settings_outlined), label: 'Settings'),
          NavigationDestination(icon: Icon(Icons.account_balance_outlined), label: 'Wallet'),
        ],
      ),
    );
  }
}

/// TAB 1 — Home: connect/disconnect + status
class HomePage extends StatelessWidget {
  const HomePage({super.key});
  @override
  Widget build(BuildContext context) {
    final plugin = context.watch<ReownPlugin>();
    final modal = plugin.modal!;

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            plugin.isConnected ? Icons.check_circle : Icons.cancel,
            size: 48,
            color: plugin.isConnected ? Colors.green : Colors.red,
          ),
          const SizedBox(height: 8),
          Text(plugin.isConnected ? 'Connected' : 'Not connected'),
          const SizedBox(height: 16),

          // Built-in buttons (they keep state in sync for you)
          AppKitModalConnectButton(appKit: modal),
          const SizedBox(height: 8),
          if (plugin.isConnected)
            AppKitModalAccountButton(appKitModal: modal),
        ],
      ),
    );
  }
}

/// TAB 2 — Profile: show wallet address (official button)
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});
  @override
  Widget build(BuildContext context) {
    final modal = context.watch<ReownPlugin>().modal!;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Card(
        child: ListTile(
          leading: const Icon(Icons.account_balance_wallet_outlined),
          title: const Text('Address'),
          // Shows the current address for the selected network
          subtitle: AppKitModalAddressButton(appKitModal: modal),
          trailing: Icon(
            modal.isConnected ? Icons.verified_outlined : Icons.error_outline,
            color: modal.isConnected ? Colors.green : Colors.red,
          ),
        ),
      ),
    );
  }
}

/// TAB 3 — Settings: one-tap open modal or disconnect
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});
  @override
  Widget build(BuildContext context) {
    final plugin = context.watch<ReownPlugin>();
    final modal = plugin.modal!;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SwitchListTile(
          value: plugin.isConnected,
          onChanged: (v) => v ? modal.openModalView() : plugin.disconnect(),
          title: const Text('Wallet Connection'),
          subtitle: Text(plugin.isConnected ? 'Connected' : 'Disconnected'),
          secondary: const Icon(Icons.link_outlined),
        ),
        const SizedBox(height: 12),
        ListTile(
          leading: const Icon(Icons.info_outline),
          title: const Text('About'),
          subtitle: const Text('Reown AppKit (Flutter) 1.6.0'),
        ),
      ],
    );
  }
}