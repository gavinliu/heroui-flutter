part of '../main.dart';

const _avatarVariants = <_UsageVariant>[
  (
    label: 'Sizes',
    content: _SampleRow(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        HeroAvatar(
          semanticLabel: 'Small avatar',
          initials: '',
          size: HeroSize.small,
          image: AssetImage('assets/native/avatar-blue.jpg'),
        ),
        HeroAvatar(
          semanticLabel: 'Medium avatar',
          initials: 'MD',
          image: AssetImage('assets/native/avatar-purple.jpg'),
        ),
        HeroAvatar(
          semanticLabel: 'Large avatar',
          initials: 'LG',
          size: HeroSize.large,
          image: AssetImage('assets/native/avatar-red.jpg'),
        ),
      ],
    ),
  ),
  (label: 'Default text fallback', content: _AvatarFallbacks()),
  (label: 'Soft text fallback', content: _AvatarFallbacks(soft: true)),
  (label: 'Default icon fallback', content: _AvatarFallbacks(useIcon: true)),
  (
    label: 'Soft icon fallback',
    content: _AvatarFallbacks(soft: true, useIcon: true),
  ),
  (label: 'Custom fallback', content: _AvatarCustomFallbacks()),
  (label: 'Avatar group', content: _AvatarGroups()),
  (label: 'Custom styles', content: _AvatarCustomStyles()),
];

class _AvatarFallbacks extends StatelessWidget {
  const _AvatarFallbacks({this.soft = false, this.useIcon = false});

  final bool soft, useIcon;

  @override
  Widget build(BuildContext context) => _SampleRow(
    spacing: 12,
    children: [
      for (final (label, initials, color) in const [
        ('Accent', 'AC', HeroAvatarColor.accent),
        ('Default', 'DF', HeroAvatarColor.neutral),
        ('Success', 'SC', HeroAvatarColor.success),
        ('Warning', 'WR', HeroAvatarColor.warning),
        ('Danger', 'DG', HeroAvatarColor.danger),
      ])
        HeroAvatar(
          semanticLabel: '$label placeholder',
          initials: useIcon ? '' : initials,
          fallbackStyle: _previewPlatformLabelStyle(),
          color: color,
          variant: soft ? HeroAvatarVariant.soft : HeroAvatarVariant.neutral,
        ),
    ],
  );
}

class _AvatarCustomFallbacks extends StatelessWidget {
  const _AvatarCustomFallbacks();

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    return _SampleRow(
      children: [
        HeroAvatar(
          semanticLabel: 'John Doe',
          fallback: _PreviewTintedGlyph(
            'chip-star-fill',
            size: 20,
            color: tokens.warning,
          ),
        ),
        HeroAvatar(
          semanticLabel: 'GB',
          fallbackDecoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xffec4899), Color(0xffa855f7)],
            ),
          ),
          fallback: Text(
            'GB',
            style: _previewPlatformLabelStyle(
              const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w500,
                letterSpacing: 0,
              ),
            ),
          ),
        ),
        HeroAvatar(
          semanticLabel: 'Generic profile',
          fallback: _PreviewTintedGlyph(
            'menu-person-fill',
            size: 20,
            color: tokens.muted,
          ),
        ),
      ],
    );
  }
}

class _AvatarGroups extends StatelessWidget {
  const _AvatarGroups();

  static const _profiles = [
    ('John Doe', 'JD', 'blue'),
    ('Kate Wilson', 'KW', 'green'),
    ('Emily Chen', 'EC', 'purple'),
    ('Michael Brown', 'MB', 'orange'),
  ];

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 24,
      children: [
        for (final overflow in const [false, true])
          SizedBox(
            width: 48 + 3 * 32,
            height: 48,
            child: Stack(
              children: [
                for (final (index, (name, initials, image))
                    in _profiles.indexed)
                  PositionedDirectional(
                    start: index * 32,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: tokens.background,
                        shape: BoxShape.circle,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(2),
                        child: overflow && index == 3
                            ? const HeroAvatar(
                                dimension: 44,
                                semanticLabel: 'Two more people',
                                initials: '+2',
                              )
                            : HeroAvatar(
                                dimension: 44,
                                semanticLabel: name,
                                image: AssetImage(
                                  'assets/native/avatar-$image.jpg',
                                ),
                                initials: initials,
                                fallbackDecoration: BoxDecoration(
                                  color: tokens.warning,
                                ),
                                fallbackStyle: _previewPlatformLabelStyle(
                                  TextStyle(color: tokens.warningForeground),
                                ),
                              ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _AvatarCustomStyles extends StatelessWidget {
  const _AvatarCustomStyles();

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    return _SampleRow(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        const HeroAvatar(
          dimension: 64,
          semanticLabel: 'Extra large avatar',
          initials: 'XL',
          image: AssetImage('assets/native/avatar-portrait-3.jpg'),
        ),
        HeroAvatar(
          semanticLabel: 'Square avatar',
          initials: 'SQ',
          borderRadius: BorderRadius.circular(8),
          image: const AssetImage('assets/native/avatar-portrait-5.jpg'),
        ),
        HeroAvatar(
          size: HeroSize.large,
          semanticLabel: 'Gradient border avatar',
          initials: 'GB',
          image: const AssetImage('assets/native/avatar-portrait-20.jpg'),
          imagePadding: const EdgeInsets.all(2.5),
          imageShape: CircleBorder(
            side: BorderSide(color: tokens.background, width: .5),
          ),
          background: const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xffec4899), Color(0xfff59e0b)],
              ),
            ),
          ),
        ),
        Stack(
          children: [
            const HeroAvatar(
              size: HeroSize.large,
              semanticLabel: 'Online avatar',
              applyImageOpacity: false,
              initials: 'ON',
              image: AssetImage('assets/native/avatar-portrait-23.jpg'),
            ),
            PositionedDirectional(
              end: 2,
              bottom: 2,
              child: Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: const Color(0xff00c950),
                  shape: BoxShape.circle,
                  border: Border.all(color: tokens.background),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
