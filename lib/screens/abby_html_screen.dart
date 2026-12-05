import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:url_launcher/url_launcher.dart';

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
  Future<void> _remoteDispatchQueue = Future<void>.value();

  @override
  void initState() {
    super.initState();
    // Keep the TV display awake while ABBY TV is in the foreground,
    // including while a PlayerScreen route is pushed above this screen.
    unawaited(WakelockPlus.enable());
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..addJavaScriptChannel(
        'AbbyExternal',
        onMessageReceived: (message) => _openExternal(message.message),
      )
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

  Future<void> _openExternal(String rawUrl) async {
    final uri = Uri.tryParse(rawUrl.trim());
    if (uri == null || uri.scheme != 'https' || uri.host != 'watch.plex.tv') {
      return;
    }
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Plex haijafunguka. Hakikisha una browser inayotumika kwenye TV.')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Imeshindikana kufungua Plex kwenye kifaa hiki.')),
        );
      }
      debugPrint('ABBY TV could not open Plex: $error');
    }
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
      script = "window.abbyMove && window.abbyMove('L');";
    } else if (key == LogicalKeyboardKey.arrowRight) {
      script = "window.abbyMove && window.abbyMove('R');";
    } else if (key == LogicalKeyboardKey.arrowUp) {
      script = "window.abbyMove && window.abbyMove('U');";
    } else if (key == LogicalKeyboardKey.arrowDown) {
      script = "window.abbyMove && window.abbyMove('D');";
    } else if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter ||
        key == LogicalKeyboardKey.select ||
        key == LogicalKeyboardKey.space) {
      script = "window.abbyActivateFocused && window.abbyActivateFocused();";
    } else if (key == LogicalKeyboardKey.escape ||
        key == LogicalKeyboardKey.backspace ||
        key == LogicalKeyboardKey.goBack ||
        key == LogicalKeyboardKey.browserBack) {
      unawaited(_handleBack());
      return KeyEventResult.handled;
    } else if (key == LogicalKeyboardKey.mediaPlayPause) {
      script = "document.dispatchEvent(new KeyboardEvent('keydown',{key:'MediaPlayPause',bubbles:true,cancelable:true}));";
    }

    if (script == null) return KeyEventResult.ignored;

    // Keep the Flutter focus route alive while forwarding every D-pad press
    // (including held-key repeats) into the WebView document.
    if (!node.hasFocus) node.requestFocus();

    // Serialize rapid D-pad repeats so WebView never receives them out of order.
    _remoteDispatchQueue = _remoteDispatchQueue.then((_) async {
      try {
        await _controller.runJavaScript(script!);
      } catch (error) {
        debugPrint('ABBY TV remote key dispatch failed: $error');
      }
    });
    return KeyEventResult.handled;
  }

  Future<bool> _handleBack() async {
    try {
      final result = await _controller.runJavaScriptReturningResult(
        'window.abbyHandleBack ? window.abbyHandleBack() : true;',
      );
      final handled = result == true ||
          result.toString() == 'true' ||
          result.toString() == '"true"';
      if (!handled) {
        // At ABBY TV Home there is nowhere else to go back to: exit the app.
        await SystemNavigator.pop();
      }
    } catch (error) {
      debugPrint('ABBY TV Back handling failed: $error');
      await _controller.runJavaScript(
        "document.dispatchEvent(new KeyboardEvent('keydown',{key:'Backspace',keyCode:8,which:8,bubbles:true,cancelable:true}));",
      );
    }
    return false;
  }

  @override
  void dispose() {
    _remoteFocusNode.dispose();
    unawaited(WakelockPlus.disable());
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
