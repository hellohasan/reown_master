// lib/pages/wallet_page.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData, rootBundle;
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:web3dart/web3dart.dart';

import '../plugins/reown/reown_plugin.dart';
import '../config/rpc_endpoints.dart';

class WalletPage extends StatefulWidget {
  final String tokenAddress; // ERC-20 contract address (0x...)
  final String chainId;      // e.g. 'eip155:11155111' for Sepolia
  const WalletPage({
    super.key,
    required this.tokenAddress,
    required this.chainId,
  });

  @override
  State<WalletPage> createState() => _WalletPageState();
}

class _WalletPageState extends State<WalletPage> {
  final _addrCtl = TextEditingController();
  Web3Client? _client;
  DeployedContract? _contract;
  String? _symbol;
  BigInt? _raw;
  int _decimals = 18;
  String? _err;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  @override
  void dispose() {
    _client?.dispose();
    _addrCtl.dispose();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    setState(() { _loading = true; _err = null; });
    try {
      // 1) resolve RPC for the selected chain
      final rpc = kRpcByChainId[widget.chainId];
      if (rpc == null) throw Exception('No RPC configured for ${widget.chainId}');
      _client = Web3Client(rpc, http.Client());

      // 2) load ABI from assets
      final abiJson = await rootBundle.loadString('assets/abi/erc20.json');
      final abi = ContractAbi.fromJson(abiJson, 'ERC20');

      // 3) create contract
      final tokenAddr = EthereumAddress.fromHex(widget.tokenAddress);
      _contract = DeployedContract(abi, tokenAddr);

      // 4) read symbol/decimals once
      final symFn = _contract!.function('symbol');
      final decFn = _contract!.function('decimals');

      final symRes = await _client!.call(contract: _contract!, function: symFn, params: const []);
      final decRes = await _client!.call(contract: _contract!, function: decFn, params: const []);

      _symbol   = (symRes.isNotEmpty ? symRes.first : '') as String?;
      _decimals = (decRes.isNotEmpty ? decRes.first : 18) as int;
    } catch (e) {
      _err = e.toString();
    } finally {
      if (mounted) setState(() { _loading = false; });
    }
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData('text/plain');
    final txt = data?.text?.trim() ?? '';
    if (txt.isNotEmpty) {
      _addrCtl.text = txt;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Pasted address')));
    }
  }

  Future<void> _readBalance() async {
    setState(() { _loading = true; _err = null; _raw = null; });
    try {
      final addressHex = _addrCtl.text.trim();
      if (!_looksLikeHexAddress(addressHex)) {
        throw Exception('Enter a valid EVM address (0x...)');
      }
      if (_client == null || _contract == null) {
        throw Exception('Wallet page not initialized yet.');
      }
      final user = EthereumAddress.fromHex(addressHex);
      final balFn = _contract!.function('balanceOf');
      final res = await _client!.call(contract: _contract!, function: balFn, params: [user]);
      _raw = (res.isNotEmpty ? res.first : BigInt.zero) as BigInt;
    } catch (e) {
      _err = e.toString();
    } finally {
      if (mounted) setState(() { _loading = false; });
    }
  }

  bool _looksLikeHexAddress(String s) {
    final r = RegExp(r'^0x[a-fA-F0-9]{40}$');
    return r.hasMatch(s);
  }

  String _formatBalance() {
    final raw = _raw ?? BigInt.zero;
    final d = _decimals;
    final s = raw.toString().padLeft(d + 1, '0');
    final head = s.substring(0, s.length - d);
    final tail = s.substring(s.length - d);
    final trimmedTail = tail.replaceFirst(RegExp(r'0+$'), '');
    return trimmedTail.isEmpty ? head : '$head.$trimmedTail';
  }

  @override
  Widget build(BuildContext context) {
    final plugin = context.watch<ReownPlugin>();
    final connected = plugin.isConnected;

    return Scaffold(
      appBar: AppBar(title: const Text('Wallet')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: _loading && _symbol == null
            ? const Center(child: CircularProgressIndicator())
            : _err != null && _raw == null && _symbol == null
            ? _ErrorBox(message: _err!, onRetry: _bootstrap)
            : Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Token: ${widget.tokenAddress}'),
            const SizedBox(height: 6),
            Text('Chain: ${widget.chainId}'),
            const Divider(height: 24),

            // Address input row
            TextField(
              controller: _addrCtl,
              decoration: InputDecoration(
                labelText: 'Wallet address (0x...)',
                suffixIcon: IconButton(
                  tooltip: 'Paste',
                  onPressed: _pasteFromClipboard,
                  icon: const Icon(Icons.paste_outlined),
                ),
                border: const OutlineInputBorder(),
              ),
              autocorrect: false,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Text('Status: '),
                Icon(
                  connected ? Icons.check_circle : Icons.cancel,
                  color: connected ? Colors.green : Colors.red,
                ),
                const SizedBox(width: 6),
                Text(connected ? 'Connected (Reown)' : 'Not connected'),
              ],
            ),
            const SizedBox(height: 16),

            if (_symbol != null)
              Text('Symbol: ${_symbol!}  ·  Decimals: $_decimals'),

            const SizedBox(height: 12),

            FilledButton.icon(
              onPressed: _loading ? null : _readBalance,
              icon: const Icon(Icons.refresh),
              label: const Text('Read Balance'),
            ),

            const SizedBox(height: 20),

            if (_raw != null) ...[
              const Text('Balance:', style: TextStyle(fontWeight: FontWeight.bold)),
              Text(
                '${_formatBalance()} ${_symbol ?? ''}',
                style: const TextStyle(fontSize: 18),
              ),
            ],

            if (_err != null && _raw != null) ...[
              const SizedBox(height: 12),
              _ErrorBox(message: _err!, onRetry: _readBalance),
            ],
          ],
        ),
      ),
    );
  }
}

class _ErrorBox extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorBox({required this.message, required this.onRetry, super.key});
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Error', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text(message),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}