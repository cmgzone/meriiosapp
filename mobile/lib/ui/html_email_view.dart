import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Renders an HTML email body in a WebView sized to its content.
class HtmlEmailView extends StatefulWidget {
  final String html;
  final VoidCallback? onLinkTap;
  const HtmlEmailView({super.key, required this.html, this.onLinkTap});

  @override
  State<HtmlEmailView> createState() => _HtmlEmailViewState();
}

class _HtmlEmailViewState extends State<HtmlEmailView> {
  double _height = 200;
  late final WebViewController _controller;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (request) {
            // Allow only data: URIs (our injected content). External links
            // open via the callback instead of navigating the webview.
            if (request.url.startsWith('data:') ||
                request.url == 'about:blank') {
              return NavigationDecision.navigate;
            }
            return NavigationDecision.prevent;
          },
        ),
      )
      ..addJavaScriptChannel(
        'HeightChannel',
        onMessageReceived: (msg) {
          final h = double.tryParse(msg.message);
          if (h != null && h > 0 && (h - _height).abs() > 2) {
            setState(() => _height = h);
          }
        },
      );
    _loadHtml();
  }

  void _loadHtml() {
    final wrapped =
        '''
<!DOCTYPE html>
<html>
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0">
<style>
  html, body { width: 100% !important; max-width: 100% !important; margin: 0 !important; padding: 0 !important; overflow-x: hidden !important; background: #FFFFFF !important; color-scheme: light; }
  body { font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif; font-size: 15px; line-height: 1.6; color: #111827; word-wrap: break-word; overflow-wrap: anywhere; -webkit-text-size-adjust: 100%; }
  *, *::before, *::after { box-sizing: border-box !important; max-width: 100% !important; min-width: 0 !important; }
  body > * { max-width: 100vw !important; }
  img, video, canvas, svg { max-width: 100% !important; height: auto !important; }
  table { width: 100% !important; max-width: 100% !important; table-layout: auto !important; border-collapse: collapse; }
  tbody, thead, tfoot, tr, td, th { max-width: 100% !important; }
  td, th { overflow-wrap: anywhere !important; word-break: break-word !important; white-space: normal !important; }
  div, p, section, article, header, footer, main { max-width: 100% !important; }
  a { color: #8C1D2C; }
  pre, code { white-space: pre-wrap !important; word-wrap: break-word !important; overflow-wrap: anywhere !important; }
</style>
</head>
<body>
${widget.html}
<script>
  function makeMobileFriendly() {
    document.querySelectorAll('table, tbody, thead, tfoot, tr, td, th, div, p, img').forEach(function(el) {
      el.removeAttribute('width');
      el.style.maxWidth = '100%';
      el.style.minWidth = '0';
      if (el.tagName === 'TABLE') el.style.width = '100%';
      if (el.tagName === 'IMG') el.style.height = 'auto';
    });
  }
  function reportHeight() {
    makeMobileFriendly();
    var h = Math.max(document.body.scrollHeight, document.documentElement.scrollHeight);
    if (h > 0) HeightChannel.postMessage(h.toString());
  }
  window.onload = reportHeight;
  setTimeout(reportHeight, 300);
  setTimeout(reportHeight, 1000);
</script>
</body>
</html>''';
    _controller.loadHtmlString(wrapped);
  }

  @override
  void didUpdateWidget(covariant HtmlEmailView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.html != widget.html) {
      _loadHtml();
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _height,
      child: WebViewWidget(controller: _controller),
    );
  }
}

/// Strips dangerous content and wraps HTML for safe display.
String sanitizeHtml(String input) {
  // Basic sanitization: remove script tags. The WebView navigation delegate
  // blocks external navigation, providing an additional safety layer.
  var html = input;
  html = html.replaceAll(
    RegExp(r'<script[^>]*>[\s\S]*?</script>', caseSensitive: false),
    '',
  );
  html = html.replaceAll(
    RegExp(r'<style[^>]*>[\s\S]*?</style>', caseSensitive: false),
    '',
  );
  html = html.replaceAll(
    RegExp(r'on\w+\s*=\s*"[^"]*"', caseSensitive: false),
    '',
  );
  return html;
}
