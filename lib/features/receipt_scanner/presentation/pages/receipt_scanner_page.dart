import 'dart:io';
import 'dart:developer' as developer;

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:splitz/app/router/route_names.dart';
import 'package:splitz/app/theme/app_colors.dart';
import 'package:splitz/app/widgets/animated_widgets.dart';
import 'package:splitz/features/receipt_scanner/presentation/controllers/receipt_scan_controller.dart';

class ReceiptScannerPage extends ConsumerStatefulWidget {
  const ReceiptScannerPage({super.key});

  @override
  ConsumerState<ReceiptScannerPage> createState() => _ReceiptScannerPageState();
}

class _ReceiptScannerPageState extends ConsumerState<ReceiptScannerPage> {
  CameraController? _cameraController;
  bool _isInitializing = true;
  String? _cameraError;

  @override
  void initState() {
    super.initState();
    _setupCamera();
  }

  Future<void> _setupCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        setState(() {
          _cameraError = 'Kamera tidak tersedia di perangkat ini.';
          _isInitializing = false;
        });
        return;
      }

      final backCamera = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      final controller = CameraController(
        backCamera,
        ResolutionPreset.high,
        enableAudio: false,
      );

      await controller.initialize();
      if (!mounted) return;

      setState(() {
        _cameraController = controller;
        _isInitializing = false;
      });
    } catch (e, stackTrace) {
      developer.log(
        'Error initializing receipt scanner camera',
        name: 'Splitz.ReceiptScannerPage',
        error: e,
        stackTrace: stackTrace,
      );
      if (!mounted) return;
      setState(() {
        _cameraError = 'Gagal menginisialisasi kamera. Coba opsi galeri.';
        _isInitializing = false;
      });
    }
  }

  Future<void> _captureAndProcess() async {
    final controller = _cameraController;
    if (controller == null || !controller.value.isInitialized) return;

    final scanState = ref.read(receiptScanControllerProvider);
    if (scanState.isProcessing) return;

    final xfile = await controller.takePicture();
    final tempDir = await getTemporaryDirectory();
    final target = p.join(
      tempDir.path,
      'splitz_${DateTime.now().millisecondsSinceEpoch}.jpg',
    );
    final copied = await File(xfile.path).copy(target);

    await ref
        .read(receiptScanControllerProvider.notifier)
        .processCapturedImage(copied.path);
    final latest = ref.read(receiptScanControllerProvider);
    if (!mounted) return;
    if (latest.errorMessage == null) {
      Navigator.pushNamed(context, RouteNames.verify);
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(latest.errorMessage!)));
    }
  }

  Future<void> _pickFromGallery() async {
    final scanState = ref.read(receiptScanControllerProvider);
    if (scanState.isProcessing) return;

    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);

    if (pickedFile == null) return;

    await ref
        .read(receiptScanControllerProvider.notifier)
        .processCapturedImage(pickedFile.path);
    final latest = ref.read(receiptScanControllerProvider);
    if (!mounted) return;

    if (latest.errorMessage == null) {
      Navigator.pushNamed(context, RouteNames.verify);
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(latest.errorMessage!)));
    }
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scanState = ref.watch(receiptScanControllerProvider);
    return AnimatedPageWrapper(
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          title: const Text('Scan Struk'),
          backgroundColor: Colors.white,
          foregroundColor: AppColors.textDark,
        ),
        body: Stack(
          children: <Widget>[
            Positioned.fill(child: _buildPreview()),
            if (!_isInitializing && _cameraError == null)
              Positioned.fill(
                child: IgnorePointer(
                  child: Container(color: Colors.black.withValues(alpha: 0.08)),
                ),
              ),
            if (!_isInitializing && _cameraError == null)
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 26),
                  child: AspectRatio(
                    aspectRatio: 0.72,
                    child: CustomPaint(
                      painter: _ScannerFramePainter(),
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 20),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.46),
                            borderRadius: BorderRadius.circular(100),
                          ),
                          child: const Text(
                            'Arahkan kamera ke struk',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            Positioned(
              left: 20,
              right: 20,
              bottom: 22,
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.94),
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: _ScannerModeButton(
                        label: scanState.isProcessing
                            ? 'Memproses...'
                            : 'Kamera',
                        icon: scanState.isProcessing
                            ? null
                            : Icons.camera_alt_rounded,
                        isPrimary: true,
                        isLoading: scanState.isProcessing,
                        onPressed:
                            (_cameraController == null ||
                                scanState.isProcessing)
                            ? null
                            : _captureAndProcess,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _ScannerModeButton(
                        label: 'Galeri',
                        icon: Icons.photo_library_outlined,
                        onPressed: scanState.isProcessing
                            ? null
                            : _pickFromGallery,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPreview() {
    if (_isInitializing) {
      return const ColoredBox(
        color: Colors.white,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_cameraError != null) {
      return Container(
        color: AppColors.primaryNavy,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(26, 24, 26, 110),
            child: AspectRatio(
              aspectRatio: 0.72,
              child: CustomPaint(
                painter: _ScannerFramePainter(),
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.14),
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.photo_library_outlined,
                          size: 42,
                          color: Colors.white,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _cameraError!,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.82),
                            fontWeight: FontWeight.w600,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    final controller = _cameraController;
    if (controller == null) return const SizedBox.shrink();

    return ClipRect(
      child: OverflowBox(
        alignment: Alignment.center,
        child: FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
            width: controller.value.previewSize?.height ?? 1,
            height: controller.value.previewSize?.width ?? 1,
            child: CameraPreview(controller),
          ),
        ),
      ),
    );
  }
}

class _ScannerModeButton extends StatelessWidget {
  const _ScannerModeButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.isPrimary = false,
    this.isLoading = false,
  });

  final String label;
  final IconData? icon;
  final bool isPrimary;
  final bool isLoading;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final foreground = isPrimary ? Colors.white : AppColors.primaryNavy;
    final background = isPrimary
        ? const Color(0xFF2563EB)
        : Colors.white.withValues(alpha: 0.0);

    return FilledButton.icon(
      style: FilledButton.styleFrom(
        backgroundColor: background,
        foregroundColor: foreground,
        disabledBackgroundColor: isPrimary
            ? const Color(0xFF93C5FD)
            : Colors.transparent,
        disabledForegroundColor: isPrimary ? Colors.white : AppColors.textMuted,
        elevation: 0,
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      onPressed: onPressed,
      icon: isLoading
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : Icon(icon, size: 18),
      label: Text(
        label,
        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
      ),
    );
  }
}

class _ScannerFramePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final glowPaint = Paint()
      ..color = const Color(0xFF2563EB).withValues(alpha: 0.45)
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
    final length = size.width * 0.12;
    final radius = 18.0;

    void drawCorners(Paint activePaint) {
      final path = Path()
        ..moveTo(radius, 0)
        ..lineTo(length, 0)
        ..moveTo(0, radius)
        ..lineTo(0, length)
        ..moveTo(size.width - length, 0)
        ..lineTo(size.width - radius, 0)
        ..moveTo(size.width, radius)
        ..lineTo(size.width, length)
        ..moveTo(0, size.height - length)
        ..lineTo(0, size.height - radius)
        ..moveTo(radius, size.height)
        ..lineTo(length, size.height)
        ..moveTo(size.width - length, size.height)
        ..lineTo(size.width - radius, size.height)
        ..moveTo(size.width, size.height - length)
        ..lineTo(size.width, size.height - radius);
      canvas.drawPath(path, activePaint);
    }

    drawCorners(glowPaint);
    drawCorners(paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
