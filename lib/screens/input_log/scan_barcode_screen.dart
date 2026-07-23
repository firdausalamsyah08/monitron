import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../core/services/api_services.dart';

class ScanBarcodeScreen extends StatefulWidget {
  const ScanBarcodeScreen({super.key});

  @override
  State<ScanBarcodeScreen> createState() => _ScanBarcodeScreenState();
}

class _ScanBarcodeScreenState extends State<ScanBarcodeScreen>
    with SingleTickerProviderStateMixin {
  final MobileScannerController _scannerController = MobileScannerController();
  bool _isProcessing = false;

  late final AnimationController _scanAnimController;
  late final Animation<double> _scanLineAnim;

  static const double _boxHeight = 160;

  @override
  void initState() {
    super.initState();
    _scanAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);

    _scanLineAnim = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _scanAnimController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _scanAnimController.dispose();
    _scannerController.dispose();
    super.dispose();
  }

  Future<void> _onBarcodeDetected(BarcodeCapture capture) async {
    if (_isProcessing) return;

    final barcode = capture.barcodes.firstOrNull;
    if (barcode == null || barcode.rawValue == null) return;

    final kode = barcode.rawValue!;
    setState(() => _isProcessing = true);

    // Stop scanner dulu sebelum proses — cegah "already playing" error
    try {
      await _scannerController.stop();
    } catch (_) {}

    try {
      final result = await ApiService.getAlatByBarcode(kode);

      if (!mounted) return;

      if (result != null) {
        Navigator.pop(context, result);
      } else {
        _showError('Alat dengan kode "$kode" tidak ditemukan.');
        try {
          await _scannerController.start();
        } catch (_) {}
        if (mounted) setState(() => _isProcessing = false);
      }
    } catch (e) {
      if (!mounted) return;
      _showError('Gagal menghubungi server. Cek koneksi jaringan.');
      try {
        await _scannerController.start();
      } catch (_) {}
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  void _showError(String message) {
    // Guard: jangan panggil ScaffoldMessenger jika widget sudah di-dispose
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Scan Barcode Alat'),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.flash_on),
            onPressed: () => _scannerController.toggleTorch(),
            tooltip: 'Flash',
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: _scannerController,
            onDetect: _onBarcodeDetected,
          ),

          // Overlay frame scanner + animasi garis scan
          Center(
            child: SizedBox(
              width: 260,
              height: _boxHeight,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // Border tipis kotak scan
                  Container(
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: Colors.greenAccent.withOpacity(0.6),
                        width: 1.5,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),

                  // Garis scan yang gerak naik-turun
                  AnimatedBuilder(
                    animation: _scanLineAnim,
                    builder: (context, child) {
                      final top = _scanLineAnim.value * (_boxHeight - 2);
                      return Positioned(
                        top: top,
                        left: 8,
                        right: 8,
                        child: Container(
                          height: 2.5,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(4),
                            gradient: LinearGradient(
                              colors: [
                                Colors.greenAccent.withOpacity(0),
                                Colors.greenAccent,
                                Colors.greenAccent.withOpacity(0),
                              ],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.greenAccent.withOpacity(0.8),
                                blurRadius: 8,
                                spreadRadius: 1,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),

                  // Sudut-sudut siku (corner brackets)
                  const _CornerBracket(alignment: Alignment.topLeft),
                  const _CornerBracket(alignment: Alignment.topRight),
                  const _CornerBracket(alignment: Alignment.bottomLeft),
                  const _CornerBracket(alignment: Alignment.bottomRight),
                ],
              ),
            ),
          ),

          // Label bawah
          Positioned(
            bottom: 60,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _isProcessing ? 'Memproses...' : 'Arahkan kamera ke barcode alat',
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                ),
              ),
            ),
          ),

          // Loading overlay
          if (_isProcessing)
            Container(
              color: Colors.black45,
              child: const Center(
                child: CircularProgressIndicator(color: Colors.greenAccent),
              ),
            ),
        ],
      ),
    );
  }
}

/// Sudut siku (corner bracket) di tiap pojok kotak scan,
/// biar tampilannya lebih mirip aplikasi scanner profesional.
class _CornerBracket extends StatelessWidget {
  final Alignment alignment;
  static const double _size = 24;
  static const double _thickness = 3.5;

  const _CornerBracket({required this.alignment});

  @override
  Widget build(BuildContext context) {
    final isTop = alignment.y < 0;
    final isLeft = alignment.x < 0;

    return Align(
      alignment: alignment,
      child: Container(
        width: _size,
        height: _size,
        decoration: BoxDecoration(
          border: Border(
            top: isTop
                ? const BorderSide(color: Colors.greenAccent, width: _thickness)
                : BorderSide.none,
            bottom: !isTop
                ? const BorderSide(color: Colors.greenAccent, width: _thickness)
                : BorderSide.none,
            left: isLeft
                ? const BorderSide(color: Colors.greenAccent, width: _thickness)
                : BorderSide.none,
            right: !isLeft
                ? const BorderSide(color: Colors.greenAccent, width: _thickness)
                : BorderSide.none,
          ),
          borderRadius: BorderRadius.only(
            topLeft: isTop && isLeft ? const Radius.circular(10) : Radius.zero,
            topRight: isTop && !isLeft ? const Radius.circular(10) : Radius.zero,
            bottomLeft: !isTop && isLeft ? const Radius.circular(10) : Radius.zero,
            bottomRight: !isTop && !isLeft ? const Radius.circular(10) : Radius.zero,
          ),
        ),
      ),
    );
  }
}