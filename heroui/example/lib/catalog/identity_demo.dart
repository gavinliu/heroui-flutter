import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:heroui/heroui.dart';

// A tiny embedded portrait keeps the Gallery independent of network access.
final _portrait = MemoryImage(
  base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAACgAAAAoCAIAAAADnC86AAABEUlEQVR42mP8//A4w0AAJoYBAqMW'
    '0w2wkKrBzCUfq/ipPRNJMoeR+FSNy0ryrCfKYmKsJNV6JqrbSqQWJqrbOsCpmqCLB2U+pjCc8Wun'
    '1MetnvJ0KkAwrYQwqrc/pEfiwvQoqV5noWKQwtUQ4/uhUzvlbb5LpCCVLZ7kq0yk4GhDYKi2QCDg'
    'xpkPcLaGiQD9LCbPMnKCmvgSkUiVTMS3YIgxEVkN/gYQaYkLv90k1RMELBa08yfSdDRxTI3EtjLd'
    'm/ZBGO8PbSQj7cAt3lnnRIKP4bYS43b84YRsFAEf41JKjNdxuRLT3yyk+gOX9aQGDLqPcXmXcoDm'
    'aSb62Ipp+CConWjqXUwrRmxDgA7hjGYRAMImaNjA0DkQAAAAAElFTkSuQmCC',
  ),
);

class CatalogAvatarDemo extends StatelessWidget {
  const CatalogAvatarDemo({super.key});

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 24,
    runSpacing: 16,
    children: [
      Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          HeroAvatar(
            semanticLabel: 'Alex Rivera',
            image: _portrait,
            size: HeroSize.large,
          ),
          const Text('With image'),
        ],
      ),
      const Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          HeroAvatar(
            semanticLabel: 'Morgan Lee',
            size: HeroSize.large,
            color: HeroAvatarColor.success,
          ),
          Text('Initials fallback'),
        ],
      ),
    ],
  );
}

class CatalogChipDemo extends StatelessWidget {
  const CatalogChipDemo({super.key});

  @override
  Widget build(BuildContext context) => const Column(
    spacing: 12,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          HeroChip(label: 'New'),
          HeroChip(
            label: 'Verified',
            leading: Icon(Icons.check_circle_outline),
            color: HeroChipColor.success,
            variant: HeroChipVariant.secondary,
          ),
          HeroChip(
            label: 'Maintenance',
            color: HeroChipColor.warning,
            variant: HeroChipVariant.tertiary,
          ),
          HeroChip(
            label: 'Offline',
            color: HeroChipColor.danger,
            variant: HeroChipVariant.soft,
          ),
        ],
      ),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          HeroChip(
            label: 'Small',
            size: HeroSize.small,
            color: HeroChipColor.neutral,
          ),
          HeroChip(label: 'Medium', color: HeroChipColor.neutral),
          HeroChip(
            label: 'Large',
            size: HeroSize.large,
            color: HeroChipColor.neutral,
          ),
        ],
      ),
    ],
  );
}
