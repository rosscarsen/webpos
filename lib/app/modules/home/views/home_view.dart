import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';

import 'package:get/get.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../controllers/home_controller.dart';

class HomeView extends GetView<HomeController> {
  const HomeView({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        centerTitle: true,
        leading: Obx(() {
          if (controller.canGoBack.value) {
            return IconButton(
              onPressed: () async {
                controller.webViewController.goBack();
              },
              icon: const Icon(
                Icons.arrow_back_ios_new,
                size: 20.0,
                color: Color.fromARGB(255, 13, 123, 213),
              ),
            );
          } else {
            return const SizedBox();
          }
        }),
        title: const Text(
          "WebPos connect",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: controller.reloadPage,
            icon: const Icon(
              Icons.refresh_sharp,
              color: Color.fromARGB(255, 13, 123, 213),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Stack(
          children: [
            // Keep the platform WebView mounted while loading. Removing and
            // recreating it during reload causes blank pages on some Android
            // System WebView implementations.
            WebViewWidget(controller: controller.webViewController),
            Obx(() {
              if (controller.loadError.isNotEmpty) {
                return ColoredBox(
                  color: Colors.white,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.cloud_off,
                            size: 48,
                            color: Colors.grey,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            controller.loadError.value,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          FilledButton.icon(
                            onPressed: controller.reloadPage,
                            icon: const Icon(Icons.refresh),
                            label: const Text('重试'),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }

              if (controller.isloading.value) {
                return Stack(
                  children: [
                    ModalBarrier(dismissible: false, color: Colors.grey[300]!),
                    const Center(
                      child: SpinKitFadingCube(
                        color: Colors.orange,
                        size: 50.0,
                      ),
                    ),
                  ],
                );
              }

              return const SizedBox.shrink();
            }),
          ],
        ),
      ),
    );
  }
}
