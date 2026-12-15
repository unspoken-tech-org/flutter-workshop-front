import 'package:flutter/gestures.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter/material.dart';

class HoverableCard extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onDoubleTap;
  final BorderRadius borderRadius;
  final Color? color;
  final EdgeInsets padding;
  final BorderSide borderSide;
  final double elevationOnHover;
  final double elevation;

  const HoverableCard({
    super.key,
    required this.child,
    this.onTap,
    this.onDoubleTap,
    this.borderRadius = const BorderRadius.all(Radius.circular(8.0)),
    this.color = WsColors.surface,
    this.padding = EdgeInsets.zero,
    this.borderSide = const BorderSide(color: WsColors.border),
    this.elevationOnHover = 5,
    this.elevation = 0.5,
  });

  @override
  State<HoverableCard> createState() => _HoverableCardState();
}

class _HoverableCardState extends State<HoverableCard> {
  bool _isHovered = false;

  void _onEnter(PointerEnterEvent details) {
    setState(() {
      _isHovered = true;
    });
  }

  void _onExit(PointerExitEvent details) {
    setState(() {
      _isHovered = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: _onEnter,
      onExit: _onExit,
      cursor: widget.onTap != null || widget.onDoubleTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      child: GestureDetector(
        onTap: widget.onTap,
        onDoubleTap: widget.onDoubleTap,
        child: Card(
          clipBehavior: Clip.antiAlias,
          color: widget.color,
          elevation: _isHovered ? widget.elevationOnHover : widget.elevation,
          shape: RoundedRectangleBorder(
            borderRadius: widget.borderRadius,
            side: widget.borderSide,
          ),
          child: Padding(padding: widget.padding, child: widget.child),
        ),
      ),
    );
  }
}
