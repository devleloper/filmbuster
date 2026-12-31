import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:ui_web' as ui_web;

import 'package:flutter/widgets.dart';

@JS('document.createElement')
external JSObject _createElement(JSString tag);

@JS('document.querySelectorAll')
external JSObject? _querySelectorAll(JSString selector);

@JS('requestAnimationFrame')
external int _requestAnimationFrame(JSFunction callback);

@JS('cancelAnimationFrame')
external void _cancelAnimationFrame(int id);

/// Live blurred ambient video backdrop for Flutter Web (including iOS Safari).
/// Samples the active `<video>` element onto a tiny 32x18 offscreen-sized
/// `<canvas>` scaled and CSS-blurred behind the player so we never steal the
/// DOM `<video>` node or trigger heavy GPU readbacks.
class LiveVideoAmbient extends StatefulWidget {
  const LiveVideoAmbient({super.key, required this.controller});

  final Object? controller;

  @override
  State<LiveVideoAmbient> createState() => _LiveVideoAmbientState();
}

class _LiveVideoAmbientState extends State<LiveVideoAmbient> {
  static int _nextViewId = 0;
  static const int _canvasWidth = 32;
  static const int _canvasHeight = 18;
  static const double _frameIntervalMs = 250;

  late final String _viewType;
  JSObject? _canvas;
  JSObject? _ctx;
  JSFunction? _tickFn;
  int? _rafId;
  double _lastDrawMs = -1000;
  bool _hasDrawnFrame = false;
  bool _disposed = false;

  @override
  void initState() {
    super.initState();
    _viewType = 'filmbuster-ambient-canvas-${_nextViewId++}';
    final canvas = _createElement('canvas'.toJS);
    canvas.setProperty('width'.toJS, _canvasWidth.toJS);
    canvas.setProperty('height'.toJS, _canvasHeight.toJS);
    final style = canvas.getProperty<JSObject>('style'.toJS);
    style.setProperty('width'.toJS, '100%'.toJS);
    style.setProperty('height'.toJS, '100%'.toJS);
    style.setProperty('display'.toJS, 'block'.toJS);
    style.setProperty('objectFit'.toJS, 'cover'.toJS);
    style.setProperty('pointerEvents'.toJS, 'none'.toJS);
    style.setProperty('zIndex'.toJS, '0'.toJS);
    style.setProperty('filter'.toJS, 'blur(36px) saturate(1.4)'.toJS);
    style.setProperty('webkitFilter'.toJS, 'blur(36px) saturate(1.4)'.toJS);
    style.setProperty('transform'.toJS, 'scale(1.28)'.toJS);
    style.setProperty('opacity'.toJS, '0'.toJS);
    style.setProperty('transition'.toJS, 'opacity 400ms ease-out'.toJS);

    _canvas = canvas;
    _ctx = canvas.callMethod<JSObject?>('getContext'.toJS, '2d'.toJS);

    ui_web.platformViewRegistry.registerViewFactory(
      _viewType,
      (int viewId) => canvas,
    );

    _tickFn = ((JSNumber timestamp) => _onFrame(timestamp.toDartDouble)).toJS;
    _scheduleNext();
  }

  void _scheduleNext() {
    if (_disposed || _tickFn == null) return;
    _rafId = _requestAnimationFrame(_tickFn!);
  }

  JSObject? _findActiveVideo() {
    final nodes = _querySelectorAll('video'.toJS);
    if (nodes == null) return null;
    final len = nodes.getProperty<JSNumber?>('length'.toJS)?.toDartInt ?? 0;
    for (var i = 0; i < len; i++) {
      final node = nodes.callMethod<JSObject?>('item'.toJS, i.toJS);
      if (node == null) continue;
      final readyState =
          node.getProperty<JSNumber?>('readyState'.toJS)?.toDartInt ?? 0;
      final videoWidth =
          node.getProperty<JSNumber?>('videoWidth'.toJS)?.toDartInt ?? 0;
      if (readyState < 2 || videoWidth <= 0) continue;
      final paused =
          node.getProperty<JSBoolean?>('paused'.toJS)?.toDart ?? true;
      final ended = node.getProperty<JSBoolean?>('ended'.toJS)?.toDart ?? false;
      if (paused || ended) continue;
      return node;
    }
    return null;
  }

  void _onFrame(double nowMs) {
    if (_disposed) return;
    if (nowMs - _lastDrawMs >= _frameIntervalMs) {
      _lastDrawMs = nowMs;
      final ctx = _ctx;
      final canvas = _canvas;
      final video = _findActiveVideo();
      if (ctx != null && canvas != null && video != null) {
        try {
          ctx.callMethodVarArgs<JSAny?>('drawImage'.toJS, [
            video,
            0.toJS,
            0.toJS,
            _canvasWidth.toJS,
            _canvasHeight.toJS,
          ]);
          if (!_hasDrawnFrame) {
            _hasDrawnFrame = true;
            final style = canvas.getProperty<JSObject>('style'.toJS);
            style.setProperty('opacity'.toJS, '0.82'.toJS);
          }
        } catch (_) {
          // Cross-origin untainted canvas restriction (e.g. demo streams):
          // keep the static poster reflection underneath visible.
        }
      }
    }
    _scheduleNext();
  }

  @override
  void dispose() {
    _disposed = true;
    final id = _rafId;
    if (id != null) {
      _cancelAnimationFrame(id);
      _rafId = null;
    }
    _tickFn = null;
    _ctx = null;
    _canvas = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: IgnorePointer(child: HtmlElementView(viewType: _viewType)),
    );
  }
}
