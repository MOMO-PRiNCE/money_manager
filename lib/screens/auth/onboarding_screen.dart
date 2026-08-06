import 'package:flutter/material.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _slide = 0;

  static const List<_SlideData> _slides = [
    _SlideData(
      icon: Icons.account_balance_wallet,
      bg: Color(0xFF2563EB),
      title: 'Suivez vos finances',
      sub: 'Enregistrez chaque revenu et dépense facilement, à tout moment.',
    ),
    _SlideData(
      icon: Icons.track_changes,
      bg: Color(0xFF7C3AED),
      title: 'Gérez vos budgets',
      sub: 'Définissez des budgets par catégorie et atteignez vos objectifs.',
    ),
    _SlideData(
      icon: Icons.bar_chart,
      bg: Color(0xFF0891B2),
      title: 'Analysez vos habitudes',
      sub: 'Des statistiques claires pour mieux comprendre vos finances.',
    ),
  ];

  void _next() {
    if (_slide < 2) {
      setState(() => _slide++);
    } else {
      widget.onDone();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _slides[_slide];

    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: Column(
            children: [
              Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 400),
                  color: s.bg,
                  child: Center(
                    child: Container(
                      width: 140,
                      height: 140,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(40),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.2),
                            blurRadius: 40,
                            offset: const Offset(0, 12),
                          ),
                        ],
                      ),
                      child: Icon(s.icon, size: 64, color: Colors.white),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(28, 32, 28, 40),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.title,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF0F172A),
                        letterSpacing: -0.48,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      s.sub,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFF64748B),
                        height: 1.6,
                      ),
                    ),
                    const SizedBox(height: 28),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: List.generate(_slides.length, (i) {
                            final active = i == _slide;
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              margin: EdgeInsets.only(right: i < 2 ? 6 : 0),
                              width: active ? 24 : 8,
                              height: 8,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(4),
                                color: active ? s.bg : const Color(0xFFE2E8F0),
                              ),
                            );
                          }),
                        ),
                        GestureDetector(
                          onTap: _next,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 28,
                              vertical: 13,
                            ),
                            decoration: BoxDecoration(
                              color: s.bg,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: s.bg.withValues(alpha: 0.38),
                                  blurRadius: 20,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Text(
                              _slide == 2 ? 'Commencer' : 'Suivant',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (_slide < 2)
                      GestureDetector(
                        onTap: widget.onDone,
                        child: const Padding(
                          padding: EdgeInsets.only(top: 14),
                          child: SizedBox(
                            width: double.infinity,
                            child: Text(
                              'Passer',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Color(0xFF94A3B8),
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SlideData {
  const _SlideData({
    required this.icon,
    required this.bg,
    required this.title,
    required this.sub,
  });

  final IconData icon;
  final Color bg;
  final String title;
  final String sub;
}