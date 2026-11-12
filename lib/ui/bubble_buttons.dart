import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:gradient_borders/box_borders/gradient_box_border.dart';

import 'colors.dart';

class BuildBubbleButton extends StatefulWidget {
  final VoidCallback callback;
  final Widget icon;
  final double? targetW;
  final double? targetH;
  final Color? color;
  final Color? borderColor;
  final double? blurSigmaX;
  final double? blurSigmaY;
  final double? diagonalMatrixX;
  final double? diagonalMatrixY;
  final ImageProvider? decorationImage;

  const BuildBubbleButton({
    super.key,
    required this.callback,
    required this.icon,
    this.targetW,
    this.targetH,
    this.color,
    this.borderColor,
    this.blurSigmaX,
    this.blurSigmaY,
    this.diagonalMatrixX,
    this.diagonalMatrixY,
    this.decorationImage,
  });

  @override
  State<BuildBubbleButton> createState() => BuildBubbleButtonState();
}

class BuildBubbleButtonState extends State<BuildBubbleButton> {
  static const Duration _sizeDuration = Duration(milliseconds: 900);
  static const Curve _sizeCurve = Curves.elasticOut;
  static const Duration _scaleDuration = Duration(milliseconds: 300);
  static const Curve _scaleCurve = Curves.easeInOut;

  static const Duration _softDuration = Duration(milliseconds: 350);
  static const Curve _softCurve = Curves.easeOutCubic;
  static const Duration _iconDuration = Duration(milliseconds: 250);

  double scale = 1.0;
  late double baseWidth;
  late double baseHeight;
  late double currentWidth;
  late double currentHeight;

  @override
  void initState() {
    super.initState();
    baseWidth = widget.targetW ?? 45.0;
    baseHeight = widget.targetH ?? 45.0;
    currentWidth = baseWidth;
    currentHeight = baseHeight;
  }

  @override
  void didUpdateWidget(covariant BuildBubbleButton oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.targetW != widget.targetW) {
      baseWidth = widget.targetW ?? 45.0;
      baseHeight = widget.targetH ?? 45.0;
      currentWidth = baseWidth;
      currentHeight = baseHeight;
    }
  }

  @override
  Widget build(BuildContext context) {
    final Color defaultColor = MyColors().isDark(context)
        ? Colors.white.withOpacity(0.60)
        : Colors.white60;

    return GestureDetector(
      onTapDown: (_) {
        setState(() {
          scale = 1.2;
          currentWidth = baseWidth - baseWidth / 4.7;
        });
      },
      onTapUp: (_) {
        setState(() {
          scale = 1.0;
          currentWidth = baseWidth;
        });
        widget.callback();
      },
      onTapCancel: () {
        setState(() {
          scale = 1.0;
          currentWidth = baseWidth;
        });
      },
      child: AnimatedScale(
        duration: _scaleDuration,
        scale: scale,
        curve: _scaleCurve,
        child: TweenAnimationBuilder<Color?>(
          tween: ColorTween(end: widget.borderColor ?? Colors.white70),
          duration: _softDuration,
          curve: _softCurve,
          builder: (context, borderColor, child) {
            return Container(
              decoration: BoxDecoration(
                image: widget.decorationImage != null
                    ? DecorationImage(
                        image: widget.decorationImage!,
                        fit: BoxFit.cover,
                      )
                    : null,
                border: GradientBoxBorder(
                  gradient: LinearGradient(
                    colors: [
                      borderColor ?? Colors.white70,
                      const Color(0x00FFFFFF),
                    ],
                    begin: AlignmentGeometry.topLeft,
                    end: AlignmentGeometry.bottomRight,
                  ),
                ),
                borderRadius: BorderRadius.circular(100),
              ),
              child: child,
            );
          },
          child: ClipRRect(
            borderRadius: BorderRadius.circular(100),
            child: BackdropFilter(
              filter: ImageFilter.compose(
                outer: ImageFilter.matrix(
                  widget.decorationImage == null
                      ? Matrix4.diagonal3Values(
                          widget.diagonalMatrixX ?? 1.01,
                          widget.diagonalMatrixY ?? 1.01,
                          1.0,
                        ).storage
                      : Matrix4.diagonal3Values(1, 1, 1).storage,
                ),
                inner: ImageFilter.blur(
                  sigmaX: widget.decorationImage == null
                      ? widget.blurSigmaX ?? 8
                      : 0,
                  sigmaY: widget.decorationImage == null
                      ? widget.blurSigmaY ?? 8
                      : 0,
                ),
              ),
              child: AnimatedContainer(
                duration: _sizeDuration,
                curve: _sizeCurve,
                height: currentHeight < 30 ? 30 : currentHeight,
                width: currentWidth < 30 ? 30 : currentWidth,
                child: AnimatedContainer(
                  duration: _softDuration,
                  curve: _softCurve,
                  decoration: widget.decorationImage == null
                      ? BoxDecoration(color: widget.color ?? defaultColor)
                      : BoxDecoration(color: Colors.transparent),
                  child: Center(
                    child: AnimatedSwitcher(
                      duration: _iconDuration,
                      switchInCurve: _softCurve,
                      switchOutCurve: _softCurve,
                      child: widget.icon,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
