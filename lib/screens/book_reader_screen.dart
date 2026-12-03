import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../widgets/loading_indicator.dart';

class BookReaderScreen extends StatefulWidget {
  final String title;
  final String url;

  const BookReaderScreen({Key? key, required this.title, required this.url}) : super(key: key);

  @override
  State<BookReaderScreen> createState() => _BookReaderScreenState();
}

class _BookReaderScreenState extends State<BookReaderScreen> {
  late final WebViewController _controller;
  bool _isLoading = true;
  String? _loadError;
  Uri? _initialUri;

  @override
  void initState() {
    super.initState();

    String cleanUrl = widget.url.trim();
    if (cleanUrl.contains('books.google') && !cleanUrl.contains('output=embed')) {
      cleanUrl += (cleanUrl.contains('?') ? '&' : '?') + 'output=embed';
    }
    if (cleanUrl.startsWith('http://')) {
      cleanUrl = cleanUrl.replaceFirst('http://', 'https://');
    }

    final parsedUri = Uri.tryParse(cleanUrl);
    if (parsedUri == null || !parsedUri.hasScheme || parsedUri.host.isEmpty) {
      _isLoading = false;
      _loadError = 'Đường dẫn đọc sách không hợp lệ.';
    } else {
      _initialUri = parsedUri;
    }

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.transparent)
      ..setUserAgent('Mozilla/5.0 (iPad; CPU OS 14_7_1 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/14.1.2 Mobile/15E148 Safari/604.1')
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (String url) {
            if (mounted) {
              setState(() {
                _isLoading = true;
                _loadError = null;
              });
            }
          },
          onPageFinished: (String url) {
            if (!mounted) return;

            final isDark = Theme.of(context).brightness == Brightness.dark;

            // Bộ chặn quảng cáo an toàn (không ẩn iframe trình đọc nhúng, không tạo trùng observer)
            final String darkCss = isDark
                ? 'html { filter: invert(95%) hue-rotate(180deg) !important; background: #121212 !important; } '
                    'img, video, picture, canvas { filter: invert(100%) hue-rotate(180deg) !important; }'
                : '';

            final String jsInject = '''
              (function() {
                if (window.__readerInjected) return;
                window.__readerInjected = true;

                var adSelectors = 'iframe[src*="doubleclick"], iframe[src*="googlesyndication"], iframe[id*="google_ads"], ins.adsbygoogle, .ads, .adsbygoogle, .banner, .ad-container, [id^="div-gpt-ad"], [class*="quangcao"]';

                var style = document.createElement('style');
                style.id = '__reader_style';
                style.innerHTML = adSelectors + ' { display: none !important; opacity: 0 !important; pointer-events: none !important; z-index: -9999 !important; } $darkCss';
                if (document.head) document.head.appendChild(style);

                if (!document.querySelector('meta[name="viewport"]') && document.head) {
                  var meta = document.createElement('meta');
                  meta.name = 'viewport';
                  meta.content = 'width=device-width, initial-scale=1.0, maximum-scale=5.0, user-scalable=yes';
                  document.head.appendChild(meta);
                }

                if (document.body) {
                  var observer = new MutationObserver(function() {
                    var ads = document.querySelectorAll(adSelectors + ', [style*="z-index: 2147483647"], [style*="z-index: 999999"]');
                    for (var i = 0; i < ads.length; i++) {
                      if (ads[i].style.display !== 'none') {
                        ads[i].style.display = 'none';
                        ads[i].style.width = '0px';
                        ads[i].style.height = '0px';
                      }
                    }
                  });
                  observer.observe(document.body, { childList: true, subtree: true });
                }
              })();
            ''';

            _controller.runJavaScript(jsInject);

            if (mounted) setState(() => _isLoading = false);
          },
          onWebResourceError: (WebResourceError error) {
            debugPrint('Lỗi tải trang: ${error.description}');
            if (error.isForMainFrame == true && mounted) {
              setState(() {
                _isLoading = false;
                _loadError = 'Không thể tải trang đọc sách. Vui lòng kiểm tra kết nối mạng và thử lại.';
              });
            }
          },
        ),
      );

    if (_initialUri != null) {
      _controller.loadRequest(_initialUri!);
    }
  }

  void _prevPage() {
    _controller.runJavaScript('''
      window.scrollBy({ top: -window.innerHeight * 0.8, left: 0, behavior: 'smooth' });
      var divs = document.querySelectorAll('div');
      for (var i = 0; i < divs.length; i++) {
        var style = window.getComputedStyle(divs[i]);
        if (style.overflowY === 'auto' || style.overflowY === 'scroll') {
          divs[i].scrollBy({ top: -divs[i].clientHeight * 0.8, left: 0, behavior: 'smooth' });
        }
      }
    ''');
  }

  void _nextPage() {
    _controller.runJavaScript('''
      window.scrollBy({ top: window.innerHeight * 0.8, left: 0, behavior: 'smooth' });
      var divs = document.querySelectorAll('div');
      for (var i = 0; i < divs.length; i++) {
        var style = window.getComputedStyle(divs[i]);
        if (style.overflowY === 'auto' || style.overflowY === 'scroll') {
          divs[i].scrollBy({ top: divs[i].clientHeight * 0.8, left: 0, behavior: 'smooth' });
        }
      }
    ''');
  }

  void _scrollToTop() {
    _controller.runJavaScript('''
      window.scrollTo({ top: 0, left: 0, behavior: 'smooth' });
      var divs = document.querySelectorAll('div');
      for (var i = 0; i < divs.length; i++) {
        var style = window.getComputedStyle(divs[i]);
        if (style.overflowY === 'auto' || style.overflowY === 'scroll') {
          divs[i].scrollTo({ top: 0, left: 0, behavior: 'smooth' });
        }
      }
    ''');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          widget.title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: Colors.white,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        elevation: 0,
        backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFF2563EB),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          if (_initialUri != null)
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              tooltip: 'Tải lại',
              onPressed: () {
                setState(() {
                  _isLoading = true;
                  _loadError = null;
                });
                _controller.reload();
              },
            ),
        ],
      ),
      body: SafeArea(
        child: Stack(
          children: [
            Container(color: theme.scaffoldBackgroundColor),
            if (_loadError == null) WebViewWidget(controller: _controller),
            if (_loadError != null)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.wifi_off_rounded,
                        size: 56,
                        color: theme.colorScheme.error,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _loadError!,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyLarge,
                      ),
                      if (_initialUri != null) ...[
                        const SizedBox(height: 20),
                        ElevatedButton.icon(
                          onPressed: () {
                            setState(() {
                              _isLoading = true;
                              _loadError = null;
                            });
                            _controller.loadRequest(_initialUri!);
                          },
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('Thử lại'),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            if (_isLoading)
              Container(
                color: theme.scaffoldBackgroundColor,
                child: const Center(
                  child: LoadingIndicator(message: 'Đang tải nội dung...'),
                ),
              ),
            if (_loadError == null) ...[
              Positioned(
                bottom: 88,
                right: 16,
                child: FloatingActionButton(
                  mini: true,
                  heroTag: 'btn_scroll_top',
                  backgroundColor: theme.colorScheme.primary.withOpacity(0.9),
                  foregroundColor: theme.colorScheme.onPrimary,
                  elevation: 4,
                  onPressed: _scrollToTop,
                  child: const Icon(Icons.arrow_upward_rounded),
                ),
              ),
              Positioned(
                bottom: 16,
                left: 16,
                right: 16,
                child: Row(
                  children: [
                    Expanded(
                      child: _buildNavButton(
                        context: context,
                        icon: Icons.arrow_back_ios_new_rounded,
                        label: 'Trang trước',
                        onTap: _prevPage,
                        isLeadingIcon: true,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildNavButton(
                        context: context,
                        icon: Icons.arrow_forward_ios_rounded,
                        label: 'Trang sau',
                        onTap: _nextPage,
                        isLeadingIcon: false,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildNavButton({
    required BuildContext context,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    required bool isLeadingIcon,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark
        ? const Color(0xFF1E293B).withOpacity(0.92)
        : const Color(0xFF0F172A).withOpacity(0.82);

    return Container(
      height: 52,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withOpacity(0.18),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.18),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (isLeadingIcon) ...[
                  Icon(icon, color: Colors.white, size: 18),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (!isLeadingIcon) ...[
                  const SizedBox(width: 8),
                  Icon(icon, color: Colors.white, size: 18),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}