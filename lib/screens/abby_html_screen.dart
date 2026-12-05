import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../models/channel.dart';
import 'player_screen.dart';

class AbbyHtmlScreen extends StatefulWidget {
  const AbbyHtmlScreen({super.key});

  @override
  State<AbbyHtmlScreen> createState() => _AbbyHtmlScreenState();
}

class _AbbyHtmlScreenState extends State<AbbyHtmlScreen> {
  late final WebViewController _controller;
  bool _loading = true;
  String? _loadError;
  bool _sportsInjected = false;
  final FocusNode _remoteFocusNode = FocusNode(debugLabel: 'ABBY TV remote');

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..addJavaScriptChannel(
        'AbbyPlayer',
        onMessageReceived: (message) => _handlePlayerMessage(message.message),
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            if (mounted) {
              setState(() => _loading = false);
              _remoteFocusNode.requestFocus();
            }
            _injectSportsPlaylist();
          },
          onWebResourceError: (error) {
            if (error.isForMainFrame == true && mounted) {
              setState(() {
                _loading = false;
                _loadError = error.description;
              });
            }
          },
          onNavigationRequest: (request) {
            final uri = Uri.tryParse(request.url);
            if (uri == null) return NavigationDecision.prevent;
            if (uri.scheme == 'file' || uri.scheme == 'about') {
              return NavigationDecision.navigate;
            }
            // Keep the application inside its bundled interface.
            return NavigationDecision.prevent;
          },
        ),
      )
      ..loadFlutterAsset('assets/web/abby-tv.html');
  }

  Future<void> _injectSportsPlaylist() async {
    if (_sportsInjected) return;
    _sportsInjected = true;
    try {
      final playlist = await rootBundle.loadString('assets/sports.m3u');
      await _controller.runJavaScript(
        'window.abbyMergeSportsPlaylist && '
        'window.abbyMergeSportsPlaylist(${jsonEncode(playlist)});',
      );
    } catch (error) {
      _sportsInjected = false;
      debugPrint('ABBY TV sports playlist could not be loaded: $error');
    }
  }

  Future<void> _handlePlayerMessage(String rawMessage) async {
    Map<String, dynamic> message;
    try {
      message = Map<String, dynamic>.from(jsonDecode(rawMessage) as Map);
    } catch (_) {
      return;
    }

    if (message['action'] != 'open' || !mounted) return;

    final rawUrl = message['url']?.toString().trim();
    final uri = rawUrl == null ? null : Uri.tryParse(rawUrl);
    if (uri == null ||
        !uri.hasScheme ||
        (uri.scheme != 'http' && uri.scheme != 'https')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Playback source haijaunganishwa kwa kipengele hiki bado.'),
        ),
      );
      await _controller.runJavaScript(
        "window.abbyNativePlaybackClosed && window.abbyNativePlaybackClosed();",
      );
      return;
    }

    final title = (message['title'] ?? 'ABBY TV').toString();
    final category = (message['category'] ?? 'Live TV').toString();
    final rawHeaders = message['headers'] ?? message['httpHeaders'];
    final headers = rawHeaders is Map
        ? rawHeaders.map((key, value) => MapEntry(key.toString(), value.toString()))
        : <String, String>{};
    final streamType = (message['type'] ?? message['format'] ?? message['protocol'])?.toString();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PlayerScreen(
          channel: Channel(
            id: rawUrl!,
            name: title,
            category: category,
            streamUrl: rawUrl,
            headers: headers,
            streamType: streamType,
          ),
        ),
      ),
    );

    if (mounted) {
      await _controller.runJavaScript(
        "window.abbyNativePlaybackClosed && window.abbyNativePlaybackClosed();",
      );
    }
  }

  KeyEventResult _handleRemoteKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }

    final key = event.logicalKey;
    String? script;

    if (key == LogicalKeyboardKey.arrowLeft) {
      script = "window.dispatchEvent(new KeyboardEvent('keydown',{key:'ArrowLeft',bubbles:true,cancelable:true}));";
    } else if (key == LogicalKeyboardKey.arrowRight) {
      script = "window.dispatchEvent(new KeyboardEvent('keydown',{key:'ArrowRight',bubbles:true,cancelable:true}));";
    } else if (key == LogicalKeyboardKey.arrowUp) {
      script = "window.dispatchEvent(new KeyboardEvent('keydown',{key:'ArrowUp',bubbles:true,cancelable:true}));";
    } else if (key == LogicalKeyboardKey.arrowDown) {
      script = "window.dispatchEvent(new KeyboardEvent('keydown',{key:'ArrowDown',bubbles:true,cancelable:true}));";
    } else if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter ||
        key == LogicalKeyboardKey.select ||
        key == LogicalKeyboardKey.space) {
      script = "var el=document.activeElement;if(el&&el!==document.body&&typeof el.click==='function')el.click();";
    } else if (key == LogicalKeyboardKey.escape ||
        key == LogicalKeyboardKey.backspace ||
        key == LogicalKeyboardKey.goBack ||
        key == LogicalKeyboardKey.browserBack) {
      script = "window.dispatchEvent(new KeyboardEvent('keydown',{key:'Backspace',keyCode:8,which:8,bubbles:true,cancelable:true}));";
    } else if (key == LogicalKeyboardKey.mediaPlayPause) {
      script = "window.dispatchEvent(new KeyboardEvent('keydown',{key:'MediaPlayPause',bubbles:true,cancelable:true}));";
    }

    if (script == null) return KeyEventResult.ignored;

    unawaited(
      _controller.runJavaScript(script).catchError((Object error) {
        debugPrint('ABBY TV remote key dispatch failed: $error');
      }),
    );
    return KeyEventResult.handled;
  }

  Future<bool> _handleBack() async {
    // Let the HTML interface handle Back while a sub-screen is open.
    // At the Home screen, allow Android to close the activity and return
    // to the Android TV launcher instead of trapping the user in ABBY TV.
    var hasInAppHistory = false;
    try {
      final result = await _controller.runJavaScriptReturningResult(
        "(()=>{try{return typeof S!=='undefined' && "
        "(S.route!=='home' || (Array.isArray(S.stack) && S.stack.length>0));}"
        "catch(e){return false;}})()",
      );
      hasInAppHistory = result == true ||
          result.toString() == 'true' ||
          result.toString() == '"true"';
    } catch (error) {
      debugPrint('ABBY TV back-state check failed: $error');
    }

    if (hasInAppHistory) {
      await _controller.runJavaScript(
        "window.dispatchEvent(new KeyboardEvent('keydown', "
        "{key:'Backspace',keyCode:8,which:8,bubbles:true,cancelable:true}));",
      );
      return false;
    }

    // No more ABBY TV screens to go back to: exit to Android TV launcher.
    return true;
  }

  @override
  void dispose() {
    _remoteFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: _handleBack,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Stack(
            children: [
              if (_loadError != null)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'ABBY TV interface imeshindwa kufunguka.\n$_loadError',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                )
              else
                Focus(
                  focusNode: _remoteFocusNode,
                  autofocus: true,
                  onKeyEvent: _handleRemoteKey,
                  child: WebViewWidget(controller: _controller),
                ),
              if (_loading)
                const Center(child: CircularProgressIndicator()),
            ],
          ),
        ),
      ),
    );
  }
}
