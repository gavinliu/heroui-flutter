import 'package:flutter/material.dart';
import 'package:heroui/heroui.dart';

class InputOtpDemo extends StatefulWidget {
  const InputOtpDemo({super.key});

  @override
  State<InputOtpDemo> createState() => _InputOtpDemoState();
}

class _InputOtpDemoState extends State<InputOtpDemo> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  String? _completed;

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    final completed = _completed;
    return HeroSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Verify your account',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            'Type or paste a six-digit code. Try 123-456.',
            style: TextStyle(color: tokens.muted),
          ),
          const SizedBox(height: 16),
          HeroInputOtp(
            length: 6,
            separatorAfter: 3,
            characterSet: HeroInputOtpCharacterSet.digits,
            controller: _controller,
            focusNode: _focusNode,
            onChanged: (_) {
              if (_completed != null) setState(() => _completed = null);
            },
            onComplete: (value) => setState(() => _completed = value),
          ),
          const SizedBox(height: 16),
          Semantics(
            liveRegion: true,
            child: Text(
              completed == null ? 'Waiting for a code' : 'Code complete',
              style: TextStyle(
                color: completed == null ? tokens.muted : tokens.foreground,
              ),
            ),
          ),
          const SizedBox(height: 12),
          HeroButton(
            variant: HeroButtonVariant.secondary,
            onPressed: () {
              _controller.clear();
              setState(() => _completed = null);
              _focusNode.requestFocus();
            },
            child: const Text('Clear code'),
          ),
        ],
      ),
    );
  }
}
