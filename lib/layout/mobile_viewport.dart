import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Contrainte l'app au format téléphone — plein écran sur Android/iOS,
/// cadre mobile centré sur desktop (pour le dev Linux/Web).
class MobileViewport extends StatelessWidget {
  const MobileViewport({super.key, required this.child});

  final Widget child;

  static const double designWidth = 390;
  static const double designHeight = 844;

  static bool get isNativeMobile =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  Widget build(BuildContext context) {
    if (isNativeMobile) {
      return child;
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth.isFinite ? constraints.maxWidth : designWidth;
        final maxH = constraints.maxHeight.isFinite ? constraints.maxHeight : designHeight;

        final frameW = math.min(maxW * 0.94, designWidth);
        final frameH = math.min(maxH * 0.96, designHeight);

        return ColoredBox(
          color: const Color(0xFF0A0A0A),
          child: Center(
            child: Container(
              width: frameW,
              height: frameH,
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(32),
                border: Border.all(color: Colors.white.withValues(alpha: 0.08), width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.6),
                    blurRadius: 48,
                    offset: const Offset(0, 16),
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  size: Size(frameW, frameH),
                  padding: EdgeInsets.only(
                    top: frameH * 0.048,
                    bottom: frameH * 0.028,
                  ),
                ),
                child: child,
              ),
            ),
          ),
        );
      },
    );
  }
}
