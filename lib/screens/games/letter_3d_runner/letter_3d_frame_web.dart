// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

import 'dart:convert';
import 'dart:html' as html;
import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';

final Map<String, html.IFrameElement> _frames = {};

/// WebGL three.js sahnesini iframe ile gömülü HtmlElementView.
class Letter3dFrame extends StatefulWidget {
  const Letter3dFrame({
    super.key,
    required this.viewType,
    this.onMessage,
  });

  final String viewType;
  final void Function(Map<String, dynamic> msg)? onMessage;

  static void postToGame(String viewType, Map<String, dynamic> msg) {
    final frame = _frames[viewType];
    frame?.contentWindow?.postMessage(
      {'source': 'flutter', ...msg},
      '*',
    );
  }

  @override
  State<Letter3dFrame> createState() => _Letter3dFrameState();
}

class _Letter3dFrameState extends State<Letter3dFrame> {
  html.EventListener? _listener;
  bool _registered = false;

  @override
  void initState() {
    super.initState();
    _register();
    _listener = (html.Event e) {
      if (e is! html.MessageEvent) return;
      final data = e.data;
      Map<String, dynamic>? map;
      if (data is Map) {
        map = Map<String, dynamic>.from(data);
      } else if (data is String) {
        try {
          final decoded = jsonDecode(data);
          if (decoded is Map) {
            map = Map<String, dynamic>.from(decoded);
          }
        } catch (_) {}
      }
      if (map == null) return;
      if (map['source'] != 'hece3d') return;
      widget.onMessage?.call(map);
    };
    html.window.addEventListener('message', _listener);
  }

  void _register() {
    if (_registered) return;
    _registered = true;
    ui_web.platformViewRegistry.registerViewFactory(widget.viewType, (int id) {
      final iframe = html.IFrameElement()
        ..src = 'games/hece_3d/index.html'
        ..style.border = 'none'
        ..style.width = '100%'
        ..style.height = '100%'
        ..allow = 'autoplay'
        ..setAttribute('allowfullscreen', 'true');
      _frames[widget.viewType] = iframe;
      return iframe;
    });
  }

  @override
  void dispose() {
    if (_listener != null) {
      html.window.removeEventListener('message', _listener);
    }
    _frames.remove(widget.viewType);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return HtmlElementView(viewType: widget.viewType);
  }
}
