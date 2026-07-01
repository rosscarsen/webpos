import 'dart:async';
import 'dart:convert';

import 'package:flutter/cupertino.dart';

import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';

import 'package:webpos/app/routes/app_pages.dart';
import 'package:webview_flutter/webview_flutter.dart';

class HomeController extends GetxController {
  late final WebViewController _webViewController;
  WebViewController get webViewController => _webViewController;
  RxBool isloading = true.obs;
  RxString loadError = ''.obs;
  String initUrl = "https://pericles.net/webpos.php";
  RxBool canGoBack = false.obs;
  bool _isOpeningScanner = false;
  Timer? _loadTimeout;

  @override
  void onInit() {
    _webViewController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0x00000000))
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (int progress) {
            // Update loading bar.
          },
          onPageStarted: (String url) {
            loadError.value = '';
            isloading.value = true;
            _startLoadTimeout();
          },
          onPageFinished: (String url) async {
            _loadTimeout?.cancel();
            if (!url.contains("DBName") &&
                await _webViewController.canGoBack()) {
              canGoBack.value = true;
            } else {
              canGoBack.value = false;
            }
            isloading.value = false;
          },
          onWebResourceError: (WebResourceError error) {
            // Subresource failures (images, scripts, etc.) should not replace
            // the whole page with an error state.
            if (error.isForMainFrame != true) {
              return;
            }
            _loadTimeout?.cancel();
            isloading.value = false;
            loadError.value =
                '网页加载失败 (${error.errorCode})\n${error.description}';
          },
        ),
      )
      ..addJavaScriptChannel(
        "FLUTTER_CHANNEL",
        onMessageReceived: (JavaScriptMessage message) async {
          if (message.message.toString() == "scan") {
            await _openScanner();
          }
        },
      )
      ..loadRequest(Uri.parse(initUrl));

    super.onInit();
  }

  void _startLoadTimeout() {
    _loadTimeout?.cancel();
    _loadTimeout = Timer(const Duration(seconds: 30), () {
      if (!isloading.value) {
        return;
      }
      isloading.value = false;
      loadError.value = '网页加载超时，请检查网络后重试';
    });
  }

  Future<void> reloadPage() async {
    loadError.value = '';
    isloading.value = true;
    _startLoadTimeout();
    await _webViewController.reload();
  }

  @override
  void onClose() {
    _loadTimeout?.cancel();
    super.onClose();
  }

  Future<void> _openScanner() async {
    if (_isOpeningScanner) {
      return;
    }

    _isOpeningScanner = true;
    try {
      if (!await _ensureCameraPermission()) {
        return;
      }

      final routeResult = await Get.toNamed(Routes.QRSCAN);
      if (routeResult is String && routeResult.isNotEmpty) {
        await _webViewController.runJavaScript(
          "handleSearchInputChange(${jsonEncode(routeResult)});",
        );
      }
    } finally {
      _isOpeningScanner = false;
    }
  }

  Future<bool> _ensureCameraPermission() async {
    var status = await Permission.camera.request();
    if (status.isGranted) {
      return true;
    }

    if (status.isPermanentlyDenied || status.isRestricted) {
      await _showCameraPermissionDialog(openSettings: true);
      return false;
    }

    final retry = await _showCameraPermissionDialog(openSettings: false);
    if (!retry) {
      return false;
    }

    status = await Permission.camera.request();
    if (status.isGranted) {
      return true;
    }

    await _showCameraPermissionDialog(openSettings: true);
    return false;
  }

  Future<bool> _showCameraPermissionDialog({required bool openSettings}) async {
    final context = Get.context;
    if (context == null) {
      return false;
    }

    final confirmed =
        await showCupertinoDialog<bool>(
          context: context,
          builder: (dialogContext) => CupertinoAlertDialog(
            title: const Text("需要相機權限"),
            content: Text(
              openSettings ? "請在系統設定中允許相機權限，然後返回再試。" : "掃描二維碼需要使用相機，是否重新授權？",
            ),
            actions: [
              CupertinoDialogAction(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text("取消"),
              ),
              CupertinoDialogAction(
                isDefaultAction: true,
                onPressed: () => Navigator.pop(dialogContext, true),
                child: Text(openSettings ? "前往設定" : "重新授權"),
              ),
            ],
          ),
        ) ??
        false;

    if (confirmed && openSettings) {
      await openAppSettings();
    }
    return confirmed;
  }
}
