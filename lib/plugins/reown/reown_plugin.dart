import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:reown_appkit/reown_appkit.dart';

class ReownPlugin extends ChangeNotifier {
  ReownAppKitModal? _modal;

  bool get isReady => _modal != null;
  bool get isConnected => _modal?.isConnected ?? false;
  ReownAppKitModal? get modal => _modal;

  Future<void> init(BuildContext context) async {
    final modal = ReownAppKitModal(
      context: context,
      projectId: '89b2029d61b54d70cd34a04c1816f87b', // cloud.walletconnect.com
      logLevel: LogLevel.error,
      metadata: const PairingMetadata(
        name: 'Reown Wallet Demo',
        description: 'Demo Flutter app with Reown 1.6.0',
        url: 'https://example.com',
        icons: ['https://walletconnect.com/walletconnect-logo.png'],
        redirect: Redirect(
          native: 'reownwalletdemo://',       // match your Android scheme
          universal: 'https://example.com',   // optional
        ),
      ),
    );

    // Keep UI in sync with modal lifecycle
    modal.onModalConnect.subscribe((_) => notifyListeners());
    modal.onModalUpdate.subscribe((_) => notifyListeners());
    modal.onModalDisconnect.subscribe((_) => notifyListeners());
    modal.onModalError.subscribe((_) => notifyListeners());

    await modal.init();
    _modal = modal;
    notifyListeners();
  }

  Future<void> openModal() async => _modal?.openModalView();
  Future<void> disconnect() async {
    await _modal?.disconnect();
    notifyListeners();
  }
}