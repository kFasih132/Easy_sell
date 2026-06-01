import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../atoms/app_text.dart';

/// Represents the result of a barcode scan processed by the scanner sheet.
class ScanResult {
  final bool success;
  final String message;

  const ScanResult({
    required this.success,
    required this.message,
  });

  const ScanResult.success(this.message) : success = true;
  const ScanResult.error(this.message) : success = false;
}

/// A bottom sheet that opens the camera for barcode scanning.
/// Remains open for continuous multi-scanning until explicitly closed.
///
/// Usage:
/// ```dart
/// await BarcodeScannerSheet.show(
///   context,
///   onScan: (barcode) async {
///     // Process barcode and return ScanResult
///     return const ScanResult.success('Added to cart');
///   },
/// );
/// ```
class BarcodeScannerSheet extends StatefulWidget {
  final Future<ScanResult> Function(String barcode) onScan;

  const BarcodeScannerSheet({
    super.key,
    required this.onScan,
  });

  static Future<void> show(
    BuildContext context, {
    required Future<ScanResult> Function(String barcode) onScan,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BarcodeScannerSheet(onScan: onScan),
    );
  }

  @override
  State<BarcodeScannerSheet> createState() => _BarcodeScannerSheetState();
}

class _BarcodeScannerSheetState extends State<BarcodeScannerSheet>
    with WidgetsBindingObserver {
  late final MobileScannerController _controller;
  bool _torchOn = false;

  // Scan HUD / Feedbacks
  bool _isProcessingScan = false;
  String? _lastScannedBarcode;
  DateTime? _lastScanTime;
  String? _feedbackMessage;
  bool? _feedbackSuccess;
  Timer? _feedbackTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = MobileScannerController(
      detectionSpeed: DetectionSpeed.noDuplicates,
      facing: CameraFacing.back,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _controller.stop();
    } else if (state == AppLifecycleState.resumed) {
      _controller.start();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _feedbackTimer?.cancel();
    _controller.stop();
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) async {
    final barcodes = capture.barcodes;
    if (barcodes.isEmpty) return;
    final raw = barcodes.first.rawValue;
    if (raw == null || raw.isEmpty) return;

    final now = DateTime.now();

    // Prevent immediate scanning of the same barcode (1.8 second cooldown)
    if (raw == _lastScannedBarcode &&
        _lastScanTime != null &&
        now.difference(_lastScanTime!).inMilliseconds < 1800) {
      return;
    }

    if (_isProcessingScan) return;

    setState(() {
      _isProcessingScan = true;
      _lastScannedBarcode = raw;
      _lastScanTime = now;
    });

    // Provide haptic feedback (Vibration)
    await HapticFeedback.mediumImpact();

    // Execute scan processor
    final result = await widget.onScan(raw);

    if (mounted) {
      setState(() {
        _feedbackMessage = result.message;
        _feedbackSuccess = result.success;
        _isProcessingScan = false;
      });

      // Clear the HUD toast after 2 seconds
      _feedbackTimer?.cancel();
      _feedbackTimer = Timer(const Duration(seconds: 2), () {
        if (mounted) {
          setState(() {
            _feedbackMessage = null;
            _feedbackSuccess = null;
          });
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;

    return Container(
      height: screenHeight * 0.75,
      decoration: const BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppSpacing.radiusXl3),
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            // Handle bar
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.md),
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white30,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
                ),
              ),
            ),

            // Title row
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  AppText(
                    'Continuous Scanner',
                    variant: AppTextVariant.titleLarge,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                  Row(
                    children: [
                      // Torch button
                      IconButton(
                        icon: Icon(
                          _torchOn ? Icons.flash_on : Icons.flash_off,
                          color: _torchOn ? AppColors.tertiary : Colors.white54,
                        ),
                        onPressed: () {
                          _controller.toggleTorch();
                          setState(() => _torchOn = !_torchOn);
                        },
                      ),
                      // Close button
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white),
                        onPressed: () {
                          _controller.stop();
                          Navigator.of(context).pop();
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Scanner view
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                child: Stack(
                  children: [
                    MobileScanner(
                      controller: _controller,
                      onDetect: _onDetect,
                    ),
                    // Scan overlay brackets
                    _ScanOverlay(),

                    // Scanned HUD Confirmation Toast
                    if (_feedbackMessage != null)
                      Positioned(
                        top: 20,
                        left: 20,
                        right: 20,
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0.0, end: 1.0),
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeOutBack,
                          builder: (context, value, child) {
                            return Transform.scale(
                              scale: value,
                              child: Opacity(
                                opacity: value.clamp(0.0, 1.0),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _feedbackSuccess == true
                                        ? const Color(0xFF10B981) // Emerald Green
                                        : const Color(0xFFEF4444), // Red Error
                                    borderRadius: BorderRadius.circular(12),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.3),
                                        blurRadius: 10,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        _feedbackSuccess == true
                                            ? Icons.check_circle_outline_rounded
                                            : Icons.error_outline_rounded,
                                        color: Colors.white,
                                        size: 24,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          _feedbackMessage!,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w600,
                                            fontSize: 14,
                                            fontFamily: 'Inter',
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),

                    // Scanning loading/processing visual indicator
                    if (_isProcessingScan)
                      const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primary,
                        ),
                      ),
                  ],
                ),
              ),
            ),

            // Hint text
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
              child: Column(
                children: [
                  AppText(
                    'Point camera at a barcode to scan',
                    variant: AppTextVariant.bodyMedium,
                    color: Colors.white70,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  AppText(
                    'Press close at the top-right when done',
                    variant: AppTextVariant.bodySmall,
                    color: Colors.white38,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Draws the scan area overlay with corner brackets.
class _ScanOverlay extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;
        final scanSize = w * 0.65;
        final left = (w - scanSize) / 2;
        final top = (h - scanSize) / 2;

        return CustomPaint(
          size: Size(w, h),
          painter: _OverlayPainter(
            scanRect: Rect.fromLTWH(left, top, scanSize, scanSize),
          ),
        );
      },
    );
  }
}

class _OverlayPainter extends CustomPainter {
  final Rect scanRect;

  _OverlayPainter({required this.scanRect});

  @override
  void paint(Canvas canvas, Size size) {
    final dimPaint = Paint()..color = Colors.black.withAlpha(140);

    // Draw dimmed rectangles around scanning box
    canvas.drawRect(Rect.fromLTRB(0, 0, size.width, scanRect.top), dimPaint);
    canvas.drawRect(
      Rect.fromLTRB(0, scanRect.bottom, size.width, size.height),
      dimPaint,
    );
    canvas.drawRect(
      Rect.fromLTRB(0, scanRect.top, scanRect.left, scanRect.bottom),
      dimPaint,
    );
    canvas.drawRect(
      Rect.fromLTRB(scanRect.right, scanRect.top, size.width, scanRect.bottom),
      dimPaint,
    );

    // Draw corner brackets
    final bracketPaint = Paint()
      ..color = AppColors.primary
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const bracketLen = 24.0;
    final r = scanRect;

    // Top-left
    canvas.drawLine(
      Offset(r.left, r.top + bracketLen),
      Offset(r.left, r.top),
      bracketPaint,
    );
    canvas.drawLine(
      Offset(r.left, r.top),
      Offset(r.left + bracketLen, r.top),
      bracketPaint,
    );
    // Top-right
    canvas.drawLine(
      Offset(r.right - bracketLen, r.top),
      Offset(r.right, r.top),
      bracketPaint,
    );
    canvas.drawLine(
      Offset(r.right, r.top),
      Offset(r.right, r.top + bracketLen),
      bracketPaint,
    );
    // Bottom-left
    canvas.drawLine(
      Offset(r.left, r.bottom - bracketLen),
      Offset(r.left, r.bottom),
      bracketPaint,
    );
    canvas.drawLine(
      Offset(r.left, r.bottom),
      Offset(r.left + bracketLen, r.bottom),
      bracketPaint,
    );
    // Bottom-right
    canvas.drawLine(
      Offset(r.right - bracketLen, r.bottom),
      Offset(r.right, r.bottom),
      bracketPaint,
    );
    canvas.drawLine(
      Offset(r.right, r.bottom),
      Offset(r.right, r.bottom - bracketLen),
      bracketPaint,
    );

    // Animated-like scanning red line
    final linePaint = Paint()
      ..color = AppColors.primary.withAlpha(180)
      ..strokeWidth = 2;
    canvas.drawLine(
      Offset(r.left + 8, r.top + r.height / 2),
      Offset(r.right - 8, r.top + r.height / 2),
      linePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _OverlayPainter oldDelegate) =>
      oldDelegate.scanRect != scanRect;
}
