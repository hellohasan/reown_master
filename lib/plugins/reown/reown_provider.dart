import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:reown_appkit/reown_appkit.dart';

class ReownPlugin extends ChangeNotifier {
  ReownAppKitModal? _modal;

  bool get isReady => _modal != null;
  bool get isConnected => _modal?.isConnected ?? false;

  /// Optional: expose the modal if you want to use AppKit’s ready-made buttons
  ReownAppKitModal? get modal => _modal;

  /// Init must be called with a BuildContext (AppKitModal needs it)
  Future<void> init(BuildContext context) async {
    final modal = ReownAppKitModal(
      context: context,
      projectId: '89b2029d61b54d70cd34a04c1816f87b',
      logLevel: LogLevel.error,
      metadata: const PairingMetadata(
        name: 'Reown Wallet Demo',
        description: 'Demo Flutter app with Reown 1.6.0',
        url: 'https://example.com',
        icons: ['https://walletconnect.com/walletconnect-logo.png'],
        redirect: Redirect(
          native: 'reownwalletdemo://',      // <-- match your Android scheme
          universal: 'https://example.com',  // optional, for Link Mode
          // linkMode: true,                  // enable if you set up Link Mode
        ),
      ),
      // featuresConfig, siweConfig, customWallets ... (optional)
    );

    // Subscribe to modal lifecycle events
    modal.onModalConnect.subscribe((_) {
      notifyListeners();
    });
    modal.onModalUpdate.subscribe((_) {
      notifyListeners();
    });
    modal.onModalDisconnect.subscribe((_) {
      notifyListeners();
    });
    modal.onModalError.subscribe((_) {
      // You can surface a toast/snackbar if you like
      notifyListeners();
    });

    await modal.init();
    _modal = modal;
    notifyListeners();
  }

  /// Open the Reown modal (connect / manage account)
  Future<void> openModal() async {
    await _modal?.openModalView();
  }

  /// Disconnect the active session (if any)
  Future<void> disconnect() async {
    await _modal?.disconnect();
    notifyListeners();
  }
}