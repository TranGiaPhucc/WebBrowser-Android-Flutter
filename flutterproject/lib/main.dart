import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:flutter/services.dart';
import 'BookmarkPage.dart';
import 'HistoryPage.dart';
import 'HistoryItem.dart';
import 'database.dart';
import 'InternetSpeedMeterService.dart';
import 'AdBlockService.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AdBlockService.load();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      home: WebViewExample(),
    );
  }
}

class WebViewExample extends StatefulWidget {
  const WebViewExample({super.key});

  // This widget is the home page of your application. It is stateful, meaning
  // that it has a State object (defined below) that contains fields that affect
  // how it looks.

  // This class is the configuration for the state. It holds the values (in this
  // case the title) provided by the parent (in this case the App widget) and
  // used by the build method of the State. Fields in a Widget subclass are
  // always marked "final".

  @override
  State<WebViewExample> createState() => _WebViewExampleState();
}

class _WebViewExampleState extends State<WebViewExample> {
  final TextEditingController _urlController = TextEditingController();
  late final WebViewController _webController;

  final FocusNode _urlFocusNode = FocusNode();

  List<HistoryItem> _suggestions = [];
  bool _showSuggestions = false;

  final speedService = SpeedService();

  String download = "0";
  String upload = "0";

  bool isBookmarked = false;
  String currentUrl = "";

  double progress = 0;

  @override
  //void initState() {
  Future<void> initState() async {
    super.initState();

    _urlFocusNode.unfocus();
    _showSuggestions = false;
    FocusScope.of(context).unfocus();

    /*WidgetsBinding.instance.addPostFrameCallback((_) {
      _urlFocusNode.unfocus();
      _showSuggestions = false;
      FocusScope.of(context).unfocus();
    });*/

    speedService.start();

    speedService.speedStream.listen((data) {
      setState(() {
        download = format(data["download"]!);
        upload = format(data["upload"]!);
      });
    });

    _urlController.addListener(_onUrlChanged);

    String lastUrl = "";
    final lastUrlDB = await DB.instance.getLastUrl();

    if (lastUrlDB == null) {
    lastUrl = 'https://google.com';
    }
    else {
      lastUrl = lastUrlDB;
    }

    _webController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..addJavaScriptChannel(
        'Android', // same name as your JS
        onMessageReceived: (message) async {
          final data = message.message.split("||");
          //print("URL: ${data[0]}");
          _urlController.text = data[0];
          //title = data.length > 1 ? data[1] : data[0];

          await DB.instance.insertHistory(
            HistoryItem(
              title: data.length > 1 ? data[1] : data[0],
              url: data[0],
              visitedAt: DateTime.now().toIso8601String(),
            ),
          );
        },
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (request) {
            if (AdBlockService.isBlocked(request.url)) {
              //print("🚫 Blocked: ${request.url}");
              return NavigationDecision.prevent;
            }
            //print("🔗 Clicking URL: ${request.url}");
            return NavigationDecision.navigate;
          },
          onPageStarted: (url) {
            //print("🚀 Page started: $url");
            _urlController.text = url;

            _urlFocusNode.unfocus();
            _showSuggestions = false;
            FocusScope.of(context).unfocus();
          },
          onProgress: (p) {
            setState(() {
              progress = p / 100;
            });

            if (progress >= 1.0) {
              Future.delayed(const Duration(milliseconds: 300), () {
                setState(() {
                  progress = 0;
                });
              });
            }
          },
          onPageFinished: (url) async {
            /*setState(() {
            progress = 1.0; // 👈 fill completely
          });*/
            Future.delayed(const Duration(milliseconds: 300), () {
              setState(() {
                progress = 0;
              });
            });

            _urlController.text = url;

            _urlFocusNode.unfocus();
            _showSuggestions = false;
            FocusScope.of(context).unfocus();

            currentUrl = url;
            isBookmarked = await DB.existsBookmark(url);

            await _injectJS();

            await _webController.runJavaScript('''
          (function() {
          
            function skipAds() {
              // ▶ Skip button
              let skipBtn = document.querySelector('.ytp-ad-skip-button');
              if (skipBtn) skipBtn.click();
          
              // ❌ Remove video ads overlay
              let adOverlay = document.querySelector('.ytp-ad-player-overlay');
              if (adOverlay) adOverlay.remove();
          
              // ❌ Remove ad container
              let adContainer = document.querySelector('.ad-showing');
              if (adContainer) {
                let video = document.querySelector('video');
                if (video) video.currentTime = video.duration; // skip ad
              }
          
              // ❌ Remove banner ads
              document.querySelectorAll('.ytd-display-ad-renderer, .ytd-promoted-sparkles-web-renderer')
                .forEach(el => el.remove());
            }
          
            // Run immediately
            skipAds();
          
            // Keep watching
            const observer = new MutationObserver(skipAds);
            observer.observe(document.body, { childList: true, subtree: true });
          
          })();
          ''');
            //print("✅ Page finished: $url");

            //String title = await

            /*if (_lastSavedUrl == url)
            return;
          _lastSavedUrl = url;*/

            /*await DB.instance.insertHistory(
            HistoryItem(
              title: title,
              url: url,
              visitedAt: DateTime.now().toIso8601String(),
            ),
          );*/
          },
        ),
      )
      ..loadRequest(Uri.parse(lastUrl));
  }

  String format(int bytes) {
    double kb = bytes / 1024;
    if (kb < 1024) return "${kb.toStringAsFixed(1)} KB/s";
    return "${(kb / 1024).toStringAsFixed(1)} MB/s";
  }

  Future<void> _onUrlChanged() async {
    final text = _urlController.text.trim();

    if (text.isEmpty) {
      setState(() {
        _suggestions = [];
        _showSuggestions = false;
      });
      return;
    }

    if (!_urlFocusNode.hasFocus) {
      return;
    }

    final results = await DB.instance.searchHistory(text);

    setState(() {
      _suggestions = results;
      _showSuggestions = results.isNotEmpty;
    });
  }

  void _loadUrl() {
    _urlFocusNode.unfocus();
    _showSuggestions = false;
    FocusScope.of(context).unfocus();

    String url = _urlController.text.trim();

    if (url.isEmpty)
      return;

    Uri? uri;

    if (url.startsWith('http://') || url.startsWith('https://')) {
      uri = Uri.tryParse(url);
    }
    // If it looks like a domain
    else if (_looksLikeUrl(url)) {
      uri = Uri.tryParse('https://$url');
    }
    // Otherwise treat it as a Google search
    else {
      final query = Uri.encodeComponent(url);
      uri = Uri.parse('https://www.google.com/search?q=$query');
    }

    if (uri != null) {
      _webController.loadRequest(uri);
    }

    // Auto add https if missing
    /*if (!url.startsWith('http')) {
      url = 'https://$url';
    }

    _webController.loadRequest(Uri.parse(url));*/
  }

  bool _looksLikeUrl(String input) {
    // basic browser-like detection
    return input.contains('.') && !input.contains(' ');
  }

  /*@override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Flutter WebView'),
      ),
      body: WebViewWidget(controller: _controller),
    );
  }*/

  Future<void> _injectJS() async {
    /*await _webController.runJavaScript('''
    (function() {
      var lastUrl = location.href;

      var observer = new MutationObserver(function() {
        if (location.href !== lastUrl) {
          lastUrl = location.href;

          setTimeout(function() {
            Android.postMessage(location.href + "||" + document.title);
          }, 1000);
        }
      });

      var target = document.querySelector('title');
      if (target) {
        observer.observe(target, {
          subtree: true,
          characterData: true,
          childList: true
        });
      }
    })();
  ''');*/

    await _webController.runJavaScript(r'''
    (function() {
      var lastUrl = location.href;

      var observer = new MutationObserver(function() {
        if (location.href !== lastUrl) {
          lastUrl = location.href;
          setTimeout(function() {
            Android.postMessage(location.href + "||" + (document.title || ""));
          }, 1000);
        }
      });

      var target = document.querySelector('title');
      if (target) {
        observer.observe(target, {
          subtree: true,
          characterData: true,
          childList: true
        });
      }

      Android.postMessage(location.href + "||" + (document.title || ""));
    })();
  ''');
  }

  @override
  void dispose() {
    _urlFocusNode.dispose();
    _urlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) async {
        if (await _webController.canGoBack()) {
          _webController.goBack();
        } else {
          //Navigator.of(context).pop(); // exit app
          SystemNavigator.pop();
        }
      },

        child: Scaffold(
        //appBar: AppBar(title: const Text("WebView Browser")),
        body: Container(
          color: Colors.grey,
          child: SafeArea(
            child: Stack(
              children: [
                Column(
                  children: [
                    /*Container(
                    height: MediaQuery.of(context).padding.top,
                    color: Colors.black, // 👈 status bar color
                  ),*/
                    // 🔹 URL input
                    Padding(
                      padding: const EdgeInsets.all(2.0),
                      child: Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.refresh),
                            onPressed: () {
                              _webController.reload();
                            },
                          ),
                          Expanded(
                            child: TextField(
                              controller: _urlController,
                              focusNode: _urlFocusNode,
                              autofocus: false,
                              decoration: const InputDecoration(
                                hintText: "www.google.com",
                                border: OutlineInputBorder(),
                              ),
                              onTap: () {
                                _urlController.selection = TextSelection(
                                  baseOffset: 0,
                                  extentOffset: _urlController.text.length,
                                );
                              },
                              //onSubmitted: (_) => _loadUrl(),
                              onSubmitted: (_) {
                                _urlFocusNode.unfocus();
                                setState(() {
                                  _showSuggestions = false;
                                });
                                _loadUrl();
                              },
                            ),
                          ),
                          /*const SizedBox(width: 8),

                        ElevatedButton(
                          onPressed: _loadUrl,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.grey, // button color
                          ),
                          child: const Text("Go"),
                        ),*/

                          IconButton(
                            icon: Icon(
                              isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                              color: isBookmarked ? Colors.blue : null,
                            ),
                            onPressed: () async {
                              final title = await _webController.getTitle();

                              if (isBookmarked) {
                                // ❌ Remove
                                await DB.deleteByUrl(currentUrl);

                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text("Bookmark removed")),
                                );
                              } else {
                                // ➕ Add
                                await DB.addBookmark(title ?? "No Title", currentUrl);

                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text("Bookmarked")),
                                );
                              }

                              // 🔄 Update state
                              isBookmarked = !isBookmarked;
                              setState(() {});
                            },
                          ),

                          PopupMenuButton<String>(
                            onSelected: (value) async {
                              if (value == 'history') {
                                final selectedUrl = await Navigator.push<String>(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => const HistoryPage(),
                                  ),
                                );

                                if (selectedUrl != null && selectedUrl.isNotEmpty) {
                                  _urlFocusNode.unfocus();

                                  setState(() {
                                    _urlController.text = selectedUrl;
                                    _showSuggestions = false;
                                  });

                                  _webController.loadRequest(Uri.parse(selectedUrl));
                                }
                              }
                              if (value == 'bookmark') {
                                final selectedUrl = await Navigator.push<String>(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => const BookmarkPage(),
                                  ),
                                );

                                if (selectedUrl != null && selectedUrl.isNotEmpty) {
                                  _urlFocusNode.unfocus();

                                  setState(() {
                                    _urlController.text = selectedUrl;
                                    _showSuggestions = false;
                                  });

                                  _webController.loadRequest(Uri.parse(selectedUrl));
                                }
                              }
                            },

                            itemBuilder: (context) => const [
                              PopupMenuItem(
                                value: 'history',
                                child: Text('History'),
                              ),
                              PopupMenuItem(
                                value: 'bookmark',
                                child: Text('Bookmark'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.arrow_back),
                            onPressed: () async {
                              if (await _webController.canGoBack()) {
                                _webController.goBack();
                              }
                            },
                          ),

                          IconButton(
                            icon: const Icon(Icons.arrow_forward),
                            onPressed: () async {
                              if (await _webController.canGoForward()) {
                                _webController.goForward();
                              }
                            },
                          ),
                          const Spacer(),
                          Padding(
                            padding: const EdgeInsets.only(right: 12),
                            child: Text("↑: $upload   ↓: $download"),
                          ),
                        ],
                      ),
                    ),

                    AnimatedOpacity(
                      opacity: progress == 0 ? 0 : 1,
                      duration: const Duration(milliseconds: 200),
                      child: SizedBox(
                        height: 3,
                        child: LinearProgressIndicator(
                          value: progress,
                        ),
                      ),
                    ),

                    Expanded(
                      child: GestureDetector(
                        onTap: () {
                          _urlFocusNode.unfocus();
                          //FocusScope.of(context).unfocus();
                          setState(() {
                            _showSuggestions = false;
                          });
                        },
                        child: WebViewWidget(controller: _webController),
                      ),
                    ),
                  ],
                ),

                if (_showSuggestions)
                  Positioned.fill(
                    child: GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onTap: () {
                        _urlFocusNode.unfocus();
                        //FocusScope.of(context).unfocus();
                        setState(() {
                          _showSuggestions = false;
                        });
                      },
                      child: const SizedBox(),
                    ),
                  ),

                if (_showSuggestions)
                  Positioned(
                    top: 58,
                    left: 50,
                    right: 60,
                    child: Material(
                      elevation: 6,
                      borderRadius: BorderRadius.circular(6),
                      child: Container(
                        constraints: const BoxConstraints(maxHeight: 220),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          border: Border.all(color: Colors.grey),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: ListView.builder(
                          padding: EdgeInsets.zero,
                          shrinkWrap: true,
                          itemCount: _suggestions.length,
                          itemBuilder: (context, index) {
                            final item = _suggestions[index];

                            return ListTile(
                              dense: true,
                              leading: const Icon(Icons.history),
                              title: Text(
                                item.title.isNotEmpty ? item.title : item.url,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Text(
                                item.url,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              onTap: () {
                                _urlFocusNode.unfocus();

                                setState(() {
                                  _urlController.text = item.url;
                                  _showSuggestions = false;
                                });
                                _webController.loadRequest(Uri.parse(item.url));
                              },
                            );
                          },
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}