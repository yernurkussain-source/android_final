import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';

import '../models/moodcart_link.dart';
import '../providers/orders_feed_provider.dart';

/// Scan the QR code that MoodCart shows after checkout.
/// No camera (emulator)? Paste the link instead.
class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  final _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    formats: const [BarcodeFormat.qrCode],
  );
  final _paste = TextEditingController();
  bool _handled = false;

  @override
  void dispose() {
    _controller.dispose();
    _paste.dispose();
    super.dispose();
  }

  void _handle(String raw) {
    if (_handled) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final order = MoodCartLink.parse(raw);
      _handled = true;
      final added = context.read<OrdersFeedProvider>().importOrder(order);
      messenger.showSnackBar(SnackBar(
        content: Text(added
            ? 'Order from ${order.customer.name} added'
            : 'This order is already in the list'),
      ));
      context.pushReplacement('/order/${order.id}');
    } on FormatException catch (e) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scan MoodCart order')),
      body: Column(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    MobileScanner(
                      controller: _controller,
                      onDetect: (capture) {
                        for (final code in capture.barcodes) {
                          final value = code.rawValue;
                          if (value != null) return _handle(value);
                        }
                      },
                      errorBuilder: (context, error) => const ColoredBox(
                        color: Colors.black87,
                        child: Center(
                          child: Padding(
                            padding: EdgeInsets.all(24),
                            child: Text(
                              'Camera is not available.\nPaste the link below.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.white),
                            ),
                          ),
                        ),
                      ),
                    ),
                    // Frame in the middle.
                    Center(
                      child: Container(
                        width: 220,
                        height: 220,
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.white, width: 3),
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _paste,
                      decoration: const InputDecoration(
                        hintText: 'or paste narxoz://delivery/import?d=...',
                        prefixIcon: Icon(Icons.link),
                      ),
                      onSubmitted: _handle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    tooltip: 'Add order',
                    onPressed: () => _handle(_paste.text),
                    icon: const Icon(Icons.arrow_forward),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
