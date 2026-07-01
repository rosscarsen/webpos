import 'package:get/get.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class QrscanController extends GetxController with GetSingleTickerProviderStateMixin {
  final MobileScannerController scannerController = MobileScannerController();

  @override
  void onClose() {
    scannerController.dispose();
    super.onClose();
  }
}
