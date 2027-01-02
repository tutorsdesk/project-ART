// Material is still the widget library used by this app. The deprecation
// notice points at a package this project does not depend on yet.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../auth/auth_service.dart';
import '../../theme/design_tokens.dart';
import '../../widgets/td_text.dart';
import '../../widgets/td_ui.dart';
import 'auth_widgets.dart';
import 'sign_in_screen.dart';

/// Three slides, shown once per install. Skip and the last slide both mark
/// onboarding as seen, then route to sign-in or the workspace.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({this.auth = const LocalAuthService(), super.key});

  final AuthService auth;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingSlide {
  const _OnboardingSlide({
    required this.icon,
    required this.headline,
    required this.subtitle,
  });

  final IconData icon;
  final String headline;
  final String subtitle;
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const List<_OnboardingSlide> _slides = <_OnboardingSlide>[
    _OnboardingSlide(
      icon: PhosphorIconsRegular.bookOpenText,
      headline: 'Build SSC papers in minutes',
      subtitle: 'Pick a subject and the 2027 SSC pattern sets the counts, '
          'marks and time.',
    ),
    _OnboardingSlide(
      icon: PhosphorIconsRegular.qrCode,
      headline: 'Print OMR sheets, scan in batches',
      subtitle: 'Print pink drop-out answer sheets and keep a roster '
          'for every batch.',
    ),
    _OnboardingSlide(
      icon: PhosphorIconsRegular.shieldCheck,
      headline: 'Works offline, data stays here',
      subtitle: 'Papers, rosters and scans are saved on this device, '
          'so you can work without internet.',
    ),
  ];

  final PageController _controller = PageController();
  int _page = 0;
  bool _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    if (_busy) {
      return;
    }
    setState(() => _busy = true);
    try {
      await widget.auth.markOnboardingSeen();
    } on Object {
      // If the flag cannot be saved, onboarding shows again next launch.
    }
    bool signedIn = false;
    try {
      signedIn = await widget.auth.isSignedIn();
    } on Object {
      signedIn = false;
    }
    if (!mounted) {
      return;
    }
    if (signedIn) {
      openWorkspace(context);
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (BuildContext _) => SignInScreen(auth: widget.auth),
      ),
    );
  }

  Future<void> _next() async {
    if (_page >= _slides.length - 1) {
      await _finish();
      return;
    }
    await _controller.nextPage(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool last = _page == _slides.length - 1;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(TdSpace.md),
          child: Column(
            children: <Widget>[
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _busy ? null : _finish,
                  child: const TdText(
                    'Skip',
                    style: TextStyle(color: TdColors.emerald),
                  ),
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: _slides.length,
                  onPageChanged: (int i) => setState(() => _page = i),
                  itemBuilder: (BuildContext context, int i) {
                    return _SlideView(slide: _slides[i]);
                  },
                ),
              ),
              _PageDots(count: _slides.length, current: _page),
              const SizedBox(height: TdSpace.lg),
              TdPrimaryButton(
                label: last ? 'Get Started' : 'Next',
                onPressed: _busy ? null : _next,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SlideView extends StatelessWidget {
  const _SlideView({required this.slide});

  final _OnboardingSlide slide;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        Container(
          width: 200,
          height: 200,
          decoration: BoxDecoration(
            color: TdColors.mint,
            borderRadius: BorderRadius.circular(TdRadius.card),
          ),
          child: Center(
            child: PhosphorIcon(
              slide.icon,
              size: 96,
              color: TdColors.emerald,
            ),
          ),
        ),
        const SizedBox(height: TdSpace.xl),
        TdText(
          slide.headline,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: TdColors.textPrimary,
          ),
        ),
        const SizedBox(height: TdSpace.sm),
        TdText(
          slide.subtitle,
          textAlign: TextAlign.center,
          style: const TextStyle(color: TdColors.textSecondary),
        ),
      ],
    );
  }
}

class _PageDots extends StatelessWidget {
  const _PageDots({required this.count, required this.current});

  final int count;
  final int current;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        for (int i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.symmetric(horizontal: 4),
            width: i == current ? 24 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: i == current ? TdColors.emerald : TdColors.hairline,
              borderRadius: BorderRadius.circular(TdRadius.pill),
            ),
          ),
      ],
    );
  }
}
