import 'package:flutter/material.dart';
import 'package:heroui/heroui.dart';

class HeroSkeletonDemo extends StatefulWidget {
  const HeroSkeletonDemo({super.key});

  @override
  State<HeroSkeletonDemo> createState() => _HeroSkeletonDemoState();
}

class _HeroSkeletonDemoState extends State<HeroSkeletonDemo> {
  bool _loading = true;
  int _opens = 0;

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'A single placeholder gives way to a real, interactive control.',
          style: TextStyle(color: tokens.muted),
        ),
        const SizedBox(height: 12),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: HeroSkeleton(
            isLoading: _loading,
            width: 176,
            height: 40,
            semanticLabel: 'Loading report',
            child: HeroButton(
              onPressed: () => setState(() => _opens++),
              child: Text(_opens == 0 ? 'Open report' : 'Opened $_opens times'),
            ),
          ),
        ),
        const SizedBox(height: 12),
        HeroButton(
          onPressed: () => setState(() => _loading = !_loading),
          child: Text(_loading ? 'Show content' : 'Show loading'),
        ),
      ],
    );
  }
}

class HeroSkeletonGroupDemo extends StatefulWidget {
  const HeroSkeletonGroupDemo({super.key});

  @override
  State<HeroSkeletonGroupDemo> createState() => _HeroSkeletonGroupDemoState();
}

class _HeroSkeletonGroupDemoState extends State<HeroSkeletonGroupDemo> {
  bool _loading = true;

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'These placeholders pulse together and reveal the profile together.',
          style: TextStyle(color: tokens.muted),
        ),
        const SizedBox(height: 12),
        HeroSkeletonGroup(
          isLoading: _loading,
          variant: HeroSkeletonVariant.pulse,
          semanticLabel: 'Loading profile',
          borderRadius: BorderRadius.circular(6),
          child: Row(
            children: [
              HeroSkeletonGroupItem(
                width: 48,
                height: 48,
                borderRadius: BorderRadius.circular(24),
                child: CircleAvatar(
                  radius: 24,
                  backgroundColor: tokens.accent,
                  foregroundColor: tokens.accentForeground,
                  child: const Text('AR'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const HeroSkeletonGroupItem(
                      width: 124,
                      height: 18,
                      child: Text(
                        'Alex Rivera',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(height: 6),
                    HeroSkeletonGroupItem(
                      width: 96,
                      height: 14,
                      child: Text(
                        'Product designer',
                        style: TextStyle(color: tokens.muted),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        HeroButton(
          onPressed: () => setState(() => _loading = !_loading),
          child: Text(_loading ? 'Show content' : 'Show loading'),
        ),
      ],
    );
  }
}
