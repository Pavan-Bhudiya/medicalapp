import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/utils/responsive.dart';
import 'login_screen.dart';
import 'register_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with TickerProviderStateMixin {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  late final List<AnimationController> _controllers;
  late final List<Animation<double>> _fadeAnims;
  late final List<Animation<Offset>> _slideAnims;

  final List<_OnboardSlide> _slides = const [
    _OnboardSlide(
      gradient: [Color(0xFF0A1628), Color(0xFF0D3B6E)],
      accentColor: Color(0xFF2CB9FF),
      icon: Icons.monitor_heart_rounded,
      title: 'Track Your Glucose',
      subtitle:
          'Log every reading in seconds. Visualise trends and stay ahead of highs and lows.',
    ),
    _OnboardSlide(
      gradient: [Color(0xFF0D1B2A), Color(0xFF1B4332)],
      accentColor: Color(0xFF22C55E),
      icon: Icons.medication_liquid_rounded,
      title: 'Never Miss a Dose',
      subtitle:
          'Smart medication reminders and adherence tracking keep your treatment on schedule.',
    ),
    _OnboardSlide(
      gradient: [Color(0xFF1A0533), Color(0xFF3B0764)],
      accentColor: Color(0xFFA78BFA),
      icon: Icons.restaurant_menu_rounded,
      title: 'Understand Your Diet',
      subtitle:
          'Log meals with voice, photo, or chat. See exactly how food affects your glucose.',
    ),
    _OnboardSlide(
      gradient: [Color(0xFF1C0A00), Color(0xFF7C2D12)],
      accentColor: Color(0xFFFB923C),
      icon: Icons.insights_rounded,
      title: 'Smart Health Reports',
      subtitle:
          'AI-powered reports connect glucose, meals, activity and medication into one clear picture.',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(
      _slides.length,
      (i) => AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 700),
      ),
    );
    _fadeAnims = _controllers
        .map(
          (c) => CurvedAnimation(parent: c, curve: Curves.easeOut),
        )
        .toList();
    _slideAnims = _controllers
        .map(
          (c) => Tween<Offset>(
            begin: const Offset(0, 0.18),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: c, curve: Curves.easeOutCubic)),
        )
        .toList();

    // Animate first slide in
    _controllers[0].forward();
  }

  @override
  void dispose() {
    _pageController.dispose();
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _onPageChanged(int page) {
    setState(() => _currentPage = page);
    _controllers[page].forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final slide = _slides[_currentPage];
    final size = MediaQuery.of(context).size;
    // Cap blob size on large screens
    final blobSize = Responsive.value<double>(
      context,
      mobile: size.width * 0.52,
      tablet: 280.0,
      desktop: 320.0,
    );
    // Cap horizontal padding on large screens
    final hPad = Responsive.value<double>(
      context,
      mobile: 32.0,
      tablet: 80.0,
      desktop: 140.0,
    );

    return Scaffold(
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOut,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: slide.gradient,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // ── Top bar ──────────────────────────────
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Logo pill
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(
                            color: Colors.white.withOpacity(0.15)),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.health_and_safety_rounded,
                              size: 16, color: slide.accentColor),
                          const SizedBox(width: 6),
                          const Text(
                            'DiabeTrack',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Skip
                    if (_currentPage < _slides.length - 1)
                      TextButton(
                        onPressed: () => _pageController.animateToPage(
                          _slides.length - 1,
                          duration: const Duration(milliseconds: 500),
                          curve: Curves.easeInOut,
                        ),
                        child: Text(
                          'Skip',
                          style: TextStyle(
                              color: Colors.white.withOpacity(0.5),
                              fontSize: 14),
                        ),
                      ),
                  ],
                ),
              ),

              // ── Page view ────────────────────────────
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  onPageChanged: _onPageChanged,
                  itemCount: _slides.length,
                  itemBuilder: (_, i) {
                    final s = _slides[i];
                    return FadeTransition(
                      opacity: _fadeAnims[i],
                      child: SlideTransition(
                        position: _slideAnims[i],
                        child: LayoutBuilder(
                          builder: (ctx, constraints) {
                            // Blob uses the smaller of width-based or height-based cap
                            // so it never pushes text off-screen on short devices
                            final heightBased = constraints.maxHeight * 0.42;
                            final adaptive = blobSize < heightBased
                                ? blobSize
                                : heightBased;
                            // Gap scales with available height
                            final gap = (constraints.maxHeight * 0.06)
                                .clamp(12.0, 48.0);

                            return SingleChildScrollView(
                              physics: const NeverScrollableScrollPhysics(),
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                    minHeight: constraints.maxHeight),
                                child: Padding(
                                  padding: EdgeInsets.symmetric(
                                      horizontal: hPad),
                                  child: Column(
                                    mainAxisAlignment:
                                        MainAxisAlignment.center,
                                    children: [
                                      _AnimatedBlob(
                                        accentColor: s.accentColor,
                                        icon: s.icon,
                                        size: adaptive,
                                      ),
                                      SizedBox(height: gap),
                                      Text(
                                        s.title,
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: Responsive.value(context,
                                              mobile: 28.0,
                                              tablet: 34.0,
                                              desktop: 38.0),
                                          fontWeight: FontWeight.bold,
                                          height: 1.2,
                                        ),
                                      ),
                                      SizedBox(height: gap * 0.4),
                                      Text(
                                        s.subtitle,
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: Colors.white
                                              .withOpacity(0.65),
                                          fontSize: Responsive.value(context,
                                              mobile: 15.0,
                                              tablet: 17.0,
                                              desktop: 19.0),
                                          height: 1.6,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    );
                  },
                ),
              ),

              // ── Dots ─────────────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  _slides.length,
                  (i) => AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: i == _currentPage ? 28 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i == _currentPage
                          ? slide.accentColor
                          : Colors.white.withOpacity(0.25),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 32),

              // ── CTA buttons ──────────────────────────
              Padding(
                padding: EdgeInsets.symmetric(
                    horizontal: Responsive.pagePadding(context)),
                child: _currentPage == _slides.length - 1
                    ? _FinalCta(accentColor: slide.accentColor)
                    : _NextButton(
                        accentColor: slide.accentColor,
                        onTap: () => _pageController.nextPage(
                          duration: const Duration(milliseconds: 500),
                          curve: Curves.easeInOut,
                        ),
                      ),
              ),

              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Data model for a slide
// ─────────────────────────────────────────────────────────────────────────────
class _OnboardSlide {
  final List<Color> gradient;
  final Color accentColor;
  final IconData icon;
  final String title;
  final String subtitle;

  const _OnboardSlide({
    required this.gradient,
    required this.accentColor,
    required this.icon,
    required this.title,
    required this.subtitle,
  });
}

// ─────────────────────────────────────────────────────────────────────────────
// Animated floating blob with rotating rings
// ─────────────────────────────────────────────────────────────────────────────
class _AnimatedBlob extends StatefulWidget {
  final Color accentColor;
  final IconData icon;
  final double size;

  const _AnimatedBlob({
    required this.accentColor,
    required this.icon,
    required this.size,
  });

  @override
  State<_AnimatedBlob> createState() => _AnimatedBlobState();
}

class _AnimatedBlobState extends State<_AnimatedBlob>
    with TickerProviderStateMixin {
  late final AnimationController _rotateCtrl;
  late final AnimationController _pulseCtrl;
  late final Animation<double> _pulseAnim;

  @override
  void initState() {
    super.initState();
    _rotateCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();

    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);

    _pulseAnim = Tween<double>(begin: 0.93, end: 1.07).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _rotateCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return SizedBox(
      width: s,
      height: s,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Outer rotating ring
          AnimatedBuilder(
            animation: _rotateCtrl,
            builder: (_, __) => Transform.rotate(
              angle: _rotateCtrl.value * 2 * math.pi,
              child: CustomPaint(
                size: Size(s, s),
                painter: _DashedRingPainter(
                  color: widget.accentColor.withOpacity(0.25),
                  strokeWidth: 1.5,
                  dashCount: 20,
                ),
              ),
            ),
          ),
          // Inner ring (reverse)
          AnimatedBuilder(
            animation: _rotateCtrl,
            builder: (_, __) => Transform.rotate(
              angle: -_rotateCtrl.value * 2 * math.pi,
              child: CustomPaint(
                size: Size(s * 0.78, s * 0.78),
                painter: _DashedRingPainter(
                  color: widget.accentColor.withOpacity(0.15),
                  strokeWidth: 1,
                  dashCount: 12,
                ),
              ),
            ),
          ),
          // Glow circle
          Container(
            width: s * 0.55,
            height: s * 0.55,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: widget.accentColor.withOpacity(0.12),
              boxShadow: [
                BoxShadow(
                  color: widget.accentColor.withOpacity(0.3),
                  blurRadius: 40,
                  spreadRadius: 10,
                ),
              ],
            ),
          ),
          // Pulsing icon container
          ScaleTransition(
            scale: _pulseAnim,
            child: Container(
              width: s * 0.40,
              height: s * 0.40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    widget.accentColor.withOpacity(0.9),
                    widget.accentColor.withOpacity(0.4),
                  ],
                ),
              ),
              child: Icon(
                widget.icon,
                size: s * 0.20,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Dashed ring painter
// ─────────────────────────────────────────────────────────────────────────────
class _DashedRingPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final int dashCount;

  const _DashedRingPainter({
    required this.color,
    required this.strokeWidth,
    required this.dashCount,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - strokeWidth;
    final step = (2 * math.pi) / dashCount;
    const gapFraction = 0.38;

    for (int i = 0; i < dashCount; i++) {
      final startAngle = i * step;
      final sweepAngle = step * (1 - gapFraction);
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DashedRingPainter old) => false;
}

// ─────────────────────────────────────────────────────────────────────────────
// Next button
// ─────────────────────────────────────────────────────────────────────────────
class _NextButton extends StatelessWidget {
  final Color accentColor;
  final VoidCallback onTap;

  const _NextButton({required this.accentColor, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 56,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          gradient: LinearGradient(
            colors: [accentColor, accentColor.withOpacity(0.7)],
          ),
          boxShadow: [
            BoxShadow(
              color: accentColor.withOpacity(0.4),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Next',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600)),
            SizedBox(width: 8),
            Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 20),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Final slide CTA (Login / Register)
// ─────────────────────────────────────────────────────────────────────────────
class _FinalCta extends StatelessWidget {
  final Color accentColor;

  const _FinalCta({required this.accentColor});

  @override
  Widget build(BuildContext context) {
    final isWide = !Responsive.isMobile(context);
    final loginBtn = GestureDetector(
      onTap: () => Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      ),
      child: Container(
        height: 56,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          gradient: LinearGradient(
            colors: [accentColor, accentColor.withOpacity(0.7)],
          ),
          boxShadow: [
            BoxShadow(
              color: accentColor.withOpacity(0.4),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: const Center(
          child: Text('Sign In',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600)),
        ),
      ),
    );

    final registerBtn = GestureDetector(
      onTap: () => Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const RegisterScreen()),
      ),
      child: Container(
        height: 56,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: accentColor.withOpacity(0.6)),
          color: Colors.white.withOpacity(0.05),
        ),
        child: Center(
          child: Text('Create Account',
              style: TextStyle(
                  color: accentColor,
                  fontSize: 16,
                  fontWeight: FontWeight.w600)),
        ),
      ),
    );

    if (isWide) {
      return Row(
        children: [
          Expanded(child: loginBtn),
          const SizedBox(width: 16),
          Expanded(child: registerBtn),
        ],
      );
    }

    return Column(
      children: [
        loginBtn,
        const SizedBox(height: 14),
        registerBtn,
      ],
    );
  }
}
