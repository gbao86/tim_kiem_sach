import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../utils/theme_provider.dart';
import '../widgets/loading_indicator.dart';
import '../widgets/app_empty_state.dart';

enum _ReaderPaperMode { light, sepia, dark }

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
  bool _showControls = true;
  String? _loadError;
  Uri? _initialUri;
  _ReaderPaperMode _paperMode = _ReaderPaperMode.light;
  int _zoomPercent = 100;
  bool _didInitPaperMode = false;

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
      ..setUserAgent(
        'Mozilla/5.0 (iPad; CPU OS 14_7_1 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/14.1.2 Mobile/15E148 Safari/604.1',
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) {
            if (mounted) {
              setState(() {
                _isLoading = true;
                _loadError = null;
              });
            }
          },
          onPageFinished: (_) {
            if (!mounted) return;
            _injectReaderEnhancements();
            setState(() => _isLoading = false);
          },
          onWebResourceError: (WebResourceError error) {
            debugPrint('Lỗi tải trang: ${error.description}');
            if (error.isForMainFrame == true && mounted) {
              setState(() {
                _isLoading = false;
                _loadError = 'Không thể tải trang đọc sách. Vui lòng kiểm tra kết nối mạng.';
              });
            }
          },
        ),
      );

    if (_initialUri != null) {
      _controller.loadRequest(_initialUri!);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didInitPaperMode) {
      _didInitPaperMode = true;
      final isDark = Theme.of(context).brightness == Brightness.dark;
      _paperMode = isDark ? _ReaderPaperMode.dark : _ReaderPaperMode.light;
    }
  }

  String _paperCss() {
    final zoomCss = 'body { zoom: $_zoomPercent% !important; }';
    switch (_paperMode) {
      case _ReaderPaperMode.dark:
        return 'html { filter: invert(93%) hue-rotate(180deg) !important; background: #121214 !important; } '
            'img, video, picture, canvas { filter: invert(100%) hue-rotate(180deg) !important; } $zoomCss';
      case _ReaderPaperMode.sepia:
        return 'html { filter: sepia(32%) brightness(97%) !important; background: #F5ECD7 !important; } $zoomCss';
      case _ReaderPaperMode.light:
        return 'html { filter: none !important; } $zoomCss';
    }
  }

  void _injectReaderEnhancements() {
    final themeCss = _paperCss();
    final js = '''
      (function() {
        var adSelectors = 'iframe[src*="doubleclick"], iframe[src*="googlesyndication"], iframe[id*="google_ads"], ins.adsbygoogle, .ads, .adsbygoogle, .banner, .ad-container, [id^="div-gpt-ad"], [class*="quangcao"]';

        var style = document.getElementById('__reader_style');
        if (!style) {
          style = document.createElement('style');
          style.id = '__reader_style';
          if (document.head) document.head.appendChild(style);
        }
        style.innerHTML = adSelectors + ' { display: none !important; opacity: 0 !important; pointer-events: none !important; z-index: -9999 !important; } $themeCss';

        if (!window.__readerObserverActive && document.body) {
          window.__readerObserverActive = true;
          if (!document.querySelector('meta[name="viewport"]') && document.head) {
            var meta = document.createElement('meta');
            meta.name = 'viewport';
            meta.content = 'width=device-width, initial-scale=1.0, maximum-scale=5.0, user-scalable=yes';
            document.head.appendChild(meta);
          }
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
    _controller.runJavaScript(js);
  }

  void _setPaperMode(_ReaderPaperMode mode) {
    setState(() => _paperMode = mode);
    _injectReaderEnhancements();
  }

  void _changeZoom(int delta) {
    final next = (_zoomPercent + delta).clamp(80, 150);
    if (next == _zoomPercent) return;
    setState(() => _zoomPercent = next);
    _injectReaderEnhancements();
  }

  void _scrollVertical(double factor) {
    _controller.runJavaScript('''
      window.scrollBy({ top: window.innerHeight * $factor, left: 0, behavior: 'smooth' });
      var divs = document.querySelectorAll('div');
      for (var i = 0; i < divs.length; i++) {
        var style = window.getComputedStyle(divs[i]);
        if (style.overflowY === 'auto' || style.overflowY === 'scroll') {
          divs[i].scrollBy({ top: divs[i].clientHeight * $factor, left: 0, behavior: 'smooth' });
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = AppColors.primary(isDark);

    return Scaffold(
      backgroundColor: AppColors.bg(isDark),
      appBar: _showControls
          ? AppBar(
              backgroundColor: AppColors.surface(isDark),
              title: Text(
                widget.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary(isDark),
                ),
              ),
              actions: [
                if (_initialUri != null)
                  IconButton(
                    icon: const Icon(Icons.refresh_rounded, size: 21),
                    tooltip: 'Tải lại',
                    onPressed: () {
                      setState(() {
                        _isLoading = true;
                        _loadError = null;
                      });
                      _controller.reload();
                    },
                  ),
                IconButton(
                  icon: const Icon(Icons.fullscreen_rounded, size: 22),
                  tooltip: 'Ẩn thanh công cụ',
                  onPressed: () => setState(() => _showControls = false),
                ),
              ],
            )
          : null,
      body: SafeArea(
        child: Stack(
          children: [
            if (_loadError == null) WebViewWidget(controller: _controller),
            if (_loadError != null)
              AppEmptyState(
                icon: Icons.wifi_off_rounded,
                iconColor: AppColors.danger,
                title: 'Không thể tải nội dung',
                message: _loadError!,
                actionLabel: _initialUri != null ? 'Thử lại' : null,
                onAction: _initialUri != null
                    ? () {
                        setState(() {
                          _isLoading = true;
                          _loadError = null;
                        });
                        _controller.loadRequest(_initialUri!);
                      }
                    : null,
              ),
            if (_isLoading)
              Container(
                color: AppColors.bg(isDark),
                child: const LoadingIndicator(message: 'Đang mở trang đọc...'),
              ),

            // Nút nhỏ hiện lại thanh công cụ khi đang ở Immersive Mode
            if (!_showControls && _loadError == null)
              Positioned(
                top: 12,
                right: 12,
                child: FloatingActionButton.small(
                  heroTag: 'btn_show_reader_controls',
                  backgroundColor: AppColors.surface(isDark).withOpacity(0.92),
                  foregroundColor: AppColors.textPrimary(isDark),
                  elevation: 2,
                  onPressed: () => setState(() => _showControls = true),
                  child: const Icon(Icons.fullscreen_exit_rounded, size: 20),
                ),
              ),
          ],
        ),
      ),
      bottomNavigationBar: _showControls && _loadError == null
          ? SafeArea(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.surface(isDark),
                  border: Border(top: BorderSide(color: AppColors.border(isDark))),
                ),
                child: Row(
                  children: [
                    // 3 chế độ giấy đọc: Sáng / Sepia / Tối
                    _paperDot(
                      color: const Color(0xFFFFFFFF),
                      borderColor: AppColors.border(isDark),
                      selected: _paperMode == _ReaderPaperMode.light,
                      primary: primary,
                      tooltip: 'Nền sáng',
                      onTap: () => _setPaperMode(_ReaderPaperMode.light),
                    ),
                    const SizedBox(width: 8),
                    _paperDot(
                      color: const Color(0xFFF3E5C8),
                      borderColor: const Color(0xFFD6C098),
                      selected: _paperMode == _ReaderPaperMode.sepia,
                      primary: primary,
                      tooltip: 'Giấy vàng Sepia',
                      onTap: () => _setPaperMode(_ReaderPaperMode.sepia),
                    ),
                    const SizedBox(width: 8),
                    _paperDot(
                      color: const Color(0xFF1C1C20),
                      borderColor: const Color(0xFF3F3F46),
                      selected: _paperMode == _ReaderPaperMode.dark,
                      primary: primary,
                      tooltip: 'Nền tối',
                      onTap: () => _setPaperMode(_ReaderPaperMode.dark),
                    ),
                    const SizedBox(width: 10),
                    Container(width: 1, height: 22, color: AppColors.border(isDark)),
                    IconButton(
                      icon: const Icon(Icons.text_decrease_rounded, size: 19),
                      tooltip: 'Thu nhỏ chữ',
                      onPressed: () => _changeZoom(-10),
                    ),
                    IconButton(
                      icon: const Icon(Icons.text_increase_rounded, size: 19),
                      tooltip: 'Phóng to chữ',
                      onPressed: () => _changeZoom(10),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.vertical_align_top_rounded, size: 20),
                      tooltip: 'Lên đầu trang',
                      onPressed: _scrollToTop,
                    ),
                    IconButton(
                      icon: const Icon(Icons.chevron_left_rounded, size: 24),
                      tooltip: 'Cuộn lên',
                      onPressed: () => _scrollVertical(-0.8),
                    ),
                    IconButton(
                      icon: const Icon(Icons.chevron_right_rounded, size: 24),
                      tooltip: 'Cuộn xuống',
                      onPressed: () => _scrollVertical(0.8),
                    ),
                  ],
                ),
              ),
            )
          : null,
    );
  }

  Widget _paperDot({
    required Color color,
    required Color borderColor,
    required bool selected,
    required Color primary,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? primary : borderColor,
              width: selected ? 2.5 : 1.2,
            ),
          ),
        ),
      ),
    );
  }
}
