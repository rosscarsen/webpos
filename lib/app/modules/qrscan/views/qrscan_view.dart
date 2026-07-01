import 'package:flutter/material.dart';

import 'package:get/get.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:image_picker/image_picker.dart';

import '../controllers/qrscan_controller.dart';

class QrscanView extends GetView<QrscanController> {
  const QrscanView({super.key});

  @override
  Widget build(BuildContext context) {
    final scanWindow = Rect.fromCenter(
      center: MediaQuery.sizeOf(context).center(const Offset(0, 0)),
      width: 300,
      height: 300,
    );
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text(
          "二維碼/條形碼",
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: () async {
              final picker = ImagePicker();
              final XFile? image = await picker.pickImage(
                source: ImageSource.gallery,
              );
              if (image == null) {
                return;
              }
              final BarcodeCapture? result = await controller.scannerController
                  .analyzeImage(image.path);
              if (!context.mounted) {
                return;
              }
              if (result != null) {
                final barcode = result.barcodes.isNotEmpty
                    ? result.barcodes.first.rawValue
                    : null;
                if (barcode != null && barcode.isNotEmpty) {
                  Get.back(result: barcode);
                }
              }
            },

            icon: Icon(Icons.image),
          ),
          // 闪光灯按钮
          ValueListenableBuilder<MobileScannerState>(
            valueListenable: controller.scannerController,
            builder: (context, state, child) {
              final torchOn = state.torchState == TorchState.on;
              return IconButton(
                icon: Icon(torchOn ? Icons.flash_on : Icons.flash_off),
                onPressed: () => controller.scannerController.toggleTorch(),
              );
            },
          ),
        ],
      ),

      body: Stack(
        children: [
          MobileScanner(
            scanWindow: scanWindow,
            controller: controller.scannerController,
            onDetect: (result) {
              final barcode = result.barcodes.isNotEmpty
                  ? result.barcodes.first.rawValue
                  : null;
              if (barcode != null && barcode.isNotEmpty) {
                controller.scannerController.stop();
                Get.back(result: barcode);
              }
            },
          ),
          ScanWindowOverlay(
            scanWindow: scanWindow,
            controller: controller.scannerController,
          ),
        ],
      ),
    );
  }
}

class ScanWindowOverlay extends StatefulWidget {
  final Rect scanWindow;
  final MobileScannerController controller;

  const ScanWindowOverlay({
    super.key,
    required this.scanWindow,
    required this.controller,
  });

  @override
  State<ScanWindowOverlay> createState() => _ScanWindowOverlayState();
}

class _ScanWindowOverlayState extends State<ScanWindowOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animationController;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    // 扫描线动画
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _animation =
        Tween<double>(
          begin: widget.scanWindow.top,
          end: widget.scanWindow.bottom,
        ).animate(
          CurvedAnimation(parent: _animationController, curve: Curves.linear),
        );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // 1️⃣ 半透明遮罩，扫描框挖空
        CustomPaint(
          size: Size.infinite,
          painter: _MaskPainter(scanWindow: widget.scanWindow),
        ),

        // 2️⃣ 扫描框边框
        Positioned(
          left: widget.scanWindow.left,
          top: widget.scanWindow.top,
          width: widget.scanWindow.width,
          height: widget.scanWindow.height,
          child: CustomPaint(painter: _BorderPainter()),
        ),

        // 3️⃣ 扫描线
        AnimatedBuilder(
          animation: _animationController,
          builder: (context, child) {
            return Positioned(
              left: widget.scanWindow.left,
              top: _animation.value,
              width: widget.scanWindow.width,
              child: Container(height: 3, color: Colors.white),
            );
          },
        ),
      ],
    );
  }
}

// 遮罩 Painter
class _MaskPainter extends CustomPainter {
  final Rect scanWindow;

  _MaskPainter({required this.scanWindow});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.black.withValues(alpha: 0.5);

    // 整个画布
    final outer = Path()..addRect(Rect.fromLTWH(0, 0, size.width, size.height));

    // 扫描框内路径
    final inner = Path()..addRect(scanWindow);

    // 使用 Path.combine 做差集
    final path = Path.combine(PathOperation.difference, outer, inner);

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// 边框 Painter
// 边框 Painter（只绘制四角）
class _BorderPainter extends CustomPainter {
  final double cornerLength = 20; // 角的长度
  final double strokeWidth = 3;
  final Color color = Colors.white;

  _BorderPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    // 左上角
    canvas.drawLine(Offset(0, 0), Offset(cornerLength, 0), paint);
    canvas.drawLine(Offset(0, 0), Offset(0, cornerLength), paint);

    // 右上角
    canvas.drawLine(
      Offset(size.width, 0),
      Offset(size.width - cornerLength, 0),
      paint,
    );
    canvas.drawLine(
      Offset(size.width, 0),
      Offset(size.width, cornerLength),
      paint,
    );

    // 左下角
    canvas.drawLine(
      Offset(0, size.height),
      Offset(cornerLength, size.height),
      paint,
    );
    canvas.drawLine(
      Offset(0, size.height),
      Offset(0, size.height - cornerLength),
      paint,
    );

    // 右下角
    canvas.drawLine(
      Offset(size.width, size.height),
      Offset(size.width - cornerLength, size.height),
      paint,
    );
    canvas.drawLine(
      Offset(size.width, size.height),
      Offset(size.width, size.height - cornerLength),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
