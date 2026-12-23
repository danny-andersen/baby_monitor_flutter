import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

class CameraView extends StatefulWidget {
  final String url;
  final VoidCallback onError;

  const CameraView({super.key, required this.url, required this.onError});

  @override
  State<CameraView> createState() => _CameraViewState();
}

class _CameraViewState extends State<CameraView> {
  late final WebViewController controller;
  bool _failed = false;

  @override
  void initState() {
    super.initState();

    controller = WebViewController()
      ..setBackgroundColor(Colors.black)
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (url) {
            debugPrint("Camera page loading: $url");
          },

          onPageFinished: (url) {
            debugPrint("Camera page finished: $url");
          },

          onWebResourceError: (error) {
            // Ignore errors from secondary resources.
            if (error.isForMainFrame == false) {
              return;
            }

            debugPrint("Camera WebView error: ${error.description}");

            _reportFailure();
          },

          onHttpError: (error) {
            final statusCode = error.response?.statusCode;
            final requestUrl = error.request?.uri.toString();

            debugPrint(
              "Camera HTTP error: "
              "status=$statusCode "
              "url=$requestUrl",
            );

            // Only treat an error on the main camera URL
            // as a failure of the entire camera view.
            if (requestUrl == widget.url) {
              _reportFailure();
            }
          },
        ),
      );

    _loadCamera();
  }

  void _loadCamera() {
    if (widget.url.isEmpty) return;

    _failed = false;

    controller.loadRequest(Uri.parse(widget.url));
  }

  void _reportFailure() {
    if (_failed) return;

    _failed = true;

    widget.onError();
  }

  @override
  void didUpdateWidget(covariant CameraView oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.url != widget.url) {
      _loadCamera();
    }
  }

  @override
  Widget build(BuildContext context) {
    return WebViewWidget(controller: controller);
  }
}
