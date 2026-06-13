import 'package:flutter/material.dart';

/// Breakpoints
/// mobile  : width < 600
/// tablet  : 600 <= width < 1024
/// desktop : width >= 1024
class Responsive {
  static bool isMobile(BuildContext context) =>
      MediaQuery.of(context).size.width < 600;

  static bool isTablet(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    return w >= 600 && w < 1024;
  }

  static bool isDesktop(BuildContext context) =>
      MediaQuery.of(context).size.width >= 1024;

  /// Returns a value based on current breakpoint.
  static T value<T>(
    BuildContext context, {
    required T mobile,
    T? tablet,
    T? desktop,
  }) {
    if (isDesktop(context)) return desktop ?? tablet ?? mobile;
    if (isTablet(context)) return tablet ?? mobile;
    return mobile;
  }

  /// Horizontal page padding — tighter on mobile, generous on desktop.
  static double pagePadding(BuildContext context) =>
      value(context, mobile: 20.0, tablet: 32.0, desktop: 48.0);

  /// Max content width — unconstrained on mobile, capped on larger screens.
  static double maxContentWidth(BuildContext context) =>
      value(context, mobile: double.infinity, tablet: 780.0, desktop: 1100.0);

  /// Stats grid column count.
  static int statsColumns(BuildContext context) =>
      value(context, mobile: 2, tablet: 3, desktop: 4);

  /// Whether to show a persistent side nav instead of a drawer.
  static bool showSideNav(BuildContext context) => isDesktop(context);
}

/// Wraps content with a centred, max-width constraint.
class ResponsiveCenter extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;

  const ResponsiveCenter({super.key, required this.child, this.padding});

  @override
  Widget build(BuildContext context) {
    final maxW = Responsive.maxContentWidth(context);
    final hPad = Responsive.pagePadding(context);
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxW),
        child: Padding(
          padding: padding ?? EdgeInsets.symmetric(horizontal: hPad),
          child: child,
        ),
      ),
    );
  }
}

/// Scaffold wrapper that shows a persistent side nav on desktop and a
/// standard Drawer on mobile/tablet.
class ResponsiveScaffold extends StatelessWidget {
  final Widget body;
  final Widget drawer;
  final Color? backgroundColor;

  const ResponsiveScaffold({
    super.key,
    required this.body,
    required this.drawer,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final bg = backgroundColor ?? const Color(0xFF0D0D12);
    if (Responsive.showSideNav(context)) {
      return Scaffold(
        backgroundColor: bg,
        body: Row(
          children: [
            // Persistent side nav — constrained to 260px
            SizedBox(width: 260, child: drawer),
            const VerticalDivider(
                width: 1, thickness: 1, color: Color(0xFF1F1F2E)),
            Expanded(child: body),
          ],
        ),
      );
    }
    return Scaffold(
      backgroundColor: bg,
      drawer: drawer,
      body: body,
    );
  }
}
