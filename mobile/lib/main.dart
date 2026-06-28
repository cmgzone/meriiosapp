import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'config/app_config.dart';
import 'config/brand_colors.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MerishawMailWebViewApp());
}

class MerishawMailWebViewApp extends StatelessWidget {
  const MerishawMailWebViewApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Merishaw Mail',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: BrandColors.maroon,
          primary: BrandColors.primary,
          secondary: BrandColors.gold,
          surface: Colors.white,
        ),
        scaffoldBackgroundColor: Colors.white,
        useMaterial3: true,
      ),
      home: const WebmailShell(),
    );
  }
}

class WebmailShell extends StatefulWidget {
  const WebmailShell({super.key});

  @override
  State<WebmailShell> createState() => _WebmailShellState();
}

class _WebmailShellState extends State<WebmailShell> {
  static final Uri _webmailUri = Uri.parse(AppConfig.webmailUrl);

  late final WebViewController _controller;
  var _progress = 0;
  var _isLoading = true;
  WebResourceError? _lastError;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (progress) {
            if (mounted) {
              setState(() => _progress = progress);
            }
          },
          onPageStarted: (_) {
            if (mounted) {
              setState(() {
                _isLoading = true;
                _lastError = null;
              });
            }
          },
          onPageFinished: (_) {
            if (mounted) {
              setState(() => _isLoading = false);
            }
          },
          onWebResourceError: (error) {
            if (error.isForMainFrame == true && mounted) {
              setState(() {
                _isLoading = false;
                _lastError = error;
              });
            }
          },
          onNavigationRequest: (request) {
            final uri = Uri.parse(request.url);
            if (_isTrustedWebmailUrl(uri)) {
              return NavigationDecision.navigate;
            }
            _openExternal(uri);
            return NavigationDecision.prevent;
          },
        ),
      )
      ..loadRequest(_webmailUri);
  }

  bool _isTrustedWebmailUrl(Uri uri) {
    return uri.scheme == 'https' && uri.host == _webmailUri.host;
  }

  Future<void> _openExternal(Uri uri) async {
    if (uri.scheme == 'mailto' ||
        uri.scheme == 'tel' ||
        uri.scheme == 'https') {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _goHome() async {
    setState(() {
      _isLoading = true;
      _lastError = null;
    });
    await _controller.loadRequest(_webmailUri);
  }

  Future<void> _goBack() async {
    if (await _controller.canGoBack()) {
      await _controller.goBack();
      return;
    }
    await SystemNavigator.pop();
  }

  Future<void> _reload() async {
    setState(() {
      _isLoading = true;
      _lastError = null;
    });
    await _controller.reload();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) {
          return;
        }
        if (await _controller.canGoBack()) {
          await _controller.goBack();
          return;
        }
        await SystemNavigator.pop();
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              _TopBar(onBack: _goBack, onHome: _goHome, onReload: _reload),
              if (_isLoading || _progress < 100)
                LinearProgressIndicator(
                  value: _progress == 0 ? null : _progress / 100,
                  minHeight: 2,
                  backgroundColor: BrandColors.primaryContainer,
                  color: BrandColors.maroon,
                )
              else
                const SizedBox(height: 2),
              Expanded(
                child: Stack(
                  children: [
                    WebViewWidget(controller: _controller),
                    if (_isLoading) const _LoadingOverlay(),
                    if (_lastError != null)
                      _ErrorOverlay(
                        error: _lastError!,
                        onRetry: _reload,
                        onHome: _goHome,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.onBack,
    required this.onHome,
    required this.onReload,
  });

  final VoidCallback onBack;
  final VoidCallback onHome;
  final VoidCallback onReload;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 58,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: const BoxDecoration(
        color: BrandColors.primary,
        border: Border(bottom: BorderSide(color: BrandColors.gold, width: 2)),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Back',
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back_rounded),
            color: Colors.white,
          ),
          Image.asset('assets/brand/merishaw-crest.png', width: 34, height: 34),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Merishaw Mail',
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Home',
            onPressed: onHome,
            icon: const Icon(Icons.home_outlined),
            color: BrandColors.gold,
          ),
          IconButton(
            tooltip: 'Refresh',
            onPressed: onReload,
            icon: const Icon(Icons.refresh_rounded),
            color: Colors.white,
          ),
        ],
      ),
    );
  }
}

class _LoadingOverlay extends StatelessWidget {
  const _LoadingOverlay();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.white,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              'assets/brand/merishaw-logo.png',
              width: 220,
              fit: BoxFit.contain,
            ),
            const SizedBox(height: 28),
            const SizedBox(
              width: 34,
              height: 34,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                color: BrandColors.maroon,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorOverlay extends StatelessWidget {
  const _ErrorOverlay({
    required this.error,
    required this.onRetry,
    required this.onHome,
  });

  final WebResourceError error;
  final VoidCallback onRetry;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.white,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(
                  'assets/brand/merishaw-crest.png',
                  width: 90,
                  height: 90,
                ),
                const SizedBox(height: 24),
                const Text(
                  'Could not load Merishaw Mail',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: BrandColors.primary,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  error.description,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: BrandColors.muted,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    FilledButton.icon(
                      onPressed: onRetry,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Retry'),
                    ),
                    const SizedBox(width: 12),
                    OutlinedButton.icon(
                      onPressed: onHome,
                      icon: const Icon(Icons.home_outlined),
                      label: const Text('Home'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
