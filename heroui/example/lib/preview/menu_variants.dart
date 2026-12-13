part of '../main.dart';

const _menuVariants = <_UsageVariant>[
  (label: 'Basic usage', content: _PreviewMenu(_MenuExample.actions)),
  (label: 'Sections', content: _PreviewMenu(_MenuExample.styles)),
  (label: 'Sub Menu', content: _PreviewMenu(_MenuExample.editor)),
  (label: 'Two Sub Menus', content: _PreviewMenu(_MenuExample.project)),
  (label: 'Sub Menu Groups', content: _PreviewMenu(_MenuExample.settings)),
  (label: 'Placements', content: _PreviewMenuPlacements()),
];

enum _MenuExample { actions, styles, editor, project, settings }

const _menuShortcuts = {
  'Bold': '⌘ B',
  'Italic': '⌘ I',
  'Underline': '⌘ U',
  'Left': '⌥ A',
  'Center': '⌥ H',
  'Right': '⌥ D',
};

class _PreviewMenu extends StatefulWidget {
  const _PreviewMenu(this.example);

  final _MenuExample example;

  @override
  State<_PreviewMenu> createState() => _PreviewMenuState();
}

class _PreviewMenuState extends State<_PreviewMenu> {
  Set<String> _textStyles = const {'Bold', 'Italic'};
  Set<String> _alignment = const {'Left'};
  Set<String> _notifyChannels = const {'Email', 'Push'};
  Set<String> _privacy = const {'Friends Only'};
  bool _sheet = false;
  bool _closeOnSelect = false;

  HeroMenuItem<String> _item(
    String name, {
    String? description,
    String? glyph,
    bool destructive = false,
  }) => HeroMenuItem(
    value: name,
    label: _previewText(context, name),
    description: _previewOptionalText(context, description),
    leading: glyph == null ? null : _glyph(glyph, destructive: destructive),
    leadingTopInset: description == null ? null : 4,
    destructive: destructive,
  );

  Widget _glyph(String name, {bool destructive = false}) {
    final tokens = HeroTheme.of(context);
    return _PreviewTintedGlyph(
      'menu-$name',
      size: 16,
      color: destructive ? tokens.danger : tokens.muted,
    );
  }

  HeroMenuGroup<String> _choices(
    String heading,
    List<String> names, {
    required Set<String> selectedValues,
    required ValueChanged<Set<String>> onSelectionChanged,
    required bool closeOnSelect,
    bool single = false,
    bool showShortcuts = false,
    HeroMenuIndicator indicator = HeroMenuIndicator.checkmark,
  }) => HeroMenuGroup(
    label: _previewText(context, heading),
    selectionMode: single
        ? HeroMenuSelectionMode.single
        : HeroMenuSelectionMode.multiple,
    selectedValues: selectedValues,
    onSelectionChanged: onSelectionChanged,
    disallowEmptySelection: single,
    closeOnSelect: closeOnSelect,
    entries: [
      for (final name in names)
        HeroMenuItem(
          value: name,
          label: _previewText(context, name),
          indicator: indicator,
          indicatorAtStart: true,
          trailing: showShortcuts
              ? Text(
                  _menuShortcuts[name]!,
                  style: _previewPlatformLabelStyle(
                    TextStyle(
                      color: HeroTheme.of(context).muted,
                      fontSize: 14,
                      height: 20 / 14,
                    ),
                  ),
                )
              : null,
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final example = widget.example;
    final (label, entries) = switch (example) {
      _MenuExample.actions => (
        'Actions',
        <HeroMenuEntry<String>>[
          HeroMenuGroup(
            label: _previewText(context, 'Actions'),
            spacing: _sheet ? 8 : 4,
            entries: [
              _item(
                'New file',
                description: 'Create a new file',
                glyph: 'square-plus',
              ),
              _item(
                'Copy link',
                description: 'Copy the file link',
                glyph: 'copy',
              ),
              _item(
                'Edit file',
                description: 'Make changes to the file',
                glyph: 'pencil',
              ),
            ],
          ),
          const HeroMenuDivider<String>(
            horizontalInset: 8,
            opacity: .75,
            spaceAbove: 8,
            spaceBelow: 12,
          ),
          HeroMenuGroup(
            label: _previewText(context, 'Danger zone'),
            entries: [
              _item(
                'Delete file',
                description: 'Move to trash',
                glyph: 'trash',
                destructive: true,
              ),
            ],
          ),
        ],
      ),
      _MenuExample.styles => (
        'Styles',
        [
          _choices(
            'Text Style',
            ['Bold', 'Italic', 'Underline'],
            selectedValues: _textStyles,
            onSelectionChanged: (values) =>
                setState(() => _textStyles = values),
            closeOnSelect: _closeOnSelect,
            showShortcuts: true,
          ),
          const HeroMenuDivider<String>(
            horizontalInset: 8,
            opacity: .75,
            spaceAbove: 8,
            spaceBelow: 8,
          ),
          _choices(
            'Text Alignment',
            ['Left', 'Center', 'Right'],
            single: true,
            selectedValues: _alignment,
            onSelectionChanged: (values) => setState(() => _alignment = values),
            closeOnSelect: _closeOnSelect,
            indicator: HeroMenuIndicator.dot,
            showShortcuts: true,
          ),
        ],
      ),
      _MenuExample.editor => (
        'Editor Menu',
        [
          _item('New Space', glyph: 'square-plus'),
          _beforeSubMenu,
          HeroSubMenu(
            label: _previewText(context, 'Focus'),
            indicatorAtStart: true,
            entries: [
              _item('Zen Mode', glyph: 'bell'),
              _item('Reader Mode', glyph: 'person'),
              _item('Lock Tab', glyph: 'lock'),
            ],
          ),
          _afterSubMenu,
          _item('Heading 1', glyph: 'pencil'),
          _item('List', glyph: 'copy'),
          _item('Task List', glyph: 'person'),
          const HeroMenuDivider<String>(
            horizontalInset: 8,
            opacity: .75,
            spaceAbove: 4,
            spaceBelow: 4,
          ),
          _item('Add Wikilink', glyph: 'globe'),
          _item('Configure Menu', glyph: 'palette'),
        ],
      ),
      _MenuExample.project => (
        'Project',
        [
          _item('New Project', glyph: 'square-plus'),
          _item('Rename', glyph: 'pencil'),
          _beforeSubMenu,
          HeroSubMenu(
            label: _previewText(context, 'Share'),
            leading: _glyph('person'),
            entries: [
              _item('Copy Link', glyph: 'copy'),
              _item('Email', glyph: 'bell'),
              _item('Social', glyph: 'globe'),
            ],
          ),
          HeroSubMenu(
            label: _previewText(context, 'Export'),
            leading: _glyph('globe'),
            entries: [
              _item('PDF', glyph: 'lock'),
              _item('Image', glyph: 'palette'),
              _item('Markdown', glyph: 'pencil'),
            ],
          ),
          _afterSubMenu,
          _item('Delete Project', glyph: 'trash', destructive: true),
        ],
      ),
      _MenuExample.settings => (
        'Settings',
        [
          _item('Account', glyph: 'person'),
          _item('Appearance', glyph: 'palette'),
          _beforeSubMenu,
          HeroSubMenu(
            label: _previewText(context, 'Notifications'),
            leading: _glyph('bell'),
            entries: [
              _choices(
                'Channels',
                ['Email', 'Push', 'SMS'],
                selectedValues: _notifyChannels,
                onSelectionChanged: (values) =>
                    setState(() => _notifyChannels = values),
                closeOnSelect: false,
              ),
              const HeroMenuDivider<String>(
                horizontalInset: 8,
                opacity: .75,
                spaceAbove: 8,
                spaceBelow: 8,
              ),
              _choices(
                'Visible to',
                ['Everyone', 'Friends Only', 'Nobody'],
                single: true,
                selectedValues: _privacy,
                onSelectionChanged: (values) =>
                    setState(() => _privacy = values),
                closeOnSelect: false,
                indicator: HeroMenuIndicator.dot,
              ),
            ],
          ),
          _afterSubMenu,
          _item('Privacy', glyph: 'lock'),
          _item('Language', glyph: 'globe'),
        ],
      ),
    };
    final menu = HeroMenu<String>(
      semanticLabel: _previewText(context, label),
      placement: HeroPopoverPlacement.bottom,
      alignment: HeroPopoverAlignment.center,
      width: switch (example) {
        _MenuExample.actions || _MenuExample.settings => 260,
        _MenuExample.editor => 240,
        _MenuExample.project || _MenuExample.styles => 250,
      },
      presentation: _sheet
          ? HeroPopoverPresentation.sheet
          : HeroPopoverPresentation.anchored,
      entries: entries,
      onAction: (_) {},
      triggerBuilder: (context, open, focusNode) => HeroButton(
        variant: HeroButtonVariant.secondary,
        onPressed: open,
        focusNode: focusNode,
        child: Text(
          _previewText(context, label),
          style: _previewPlatformLabelStyle(),
        ),
      ),
    );
    if (example != _MenuExample.actions && example != _MenuExample.styles) {
      final height = MediaQuery.sizeOf(context).height;
      return Padding(
        padding: EdgeInsets.only(bottom: height / 2),
        child: DefaultTextStyle.merge(
          style: _previewPlatformLabelStyle() ?? const TextStyle(),
          child: menu,
        ),
      );
    }
    final actions = example == _MenuExample.actions;
    return _PreviewStateToggle(
      label: actions ? 'BottomSheet' : 'Should Close On Select',
      description: actions
          ? 'Toggle bottom sheet presentation'
          : 'Toggle should close on select',
      value: actions ? _sheet : _closeOnSelect,
      onChanged: (value) => setState(() {
        if (actions) {
          _sheet = value;
        } else {
          _closeOnSelect = value;
        }
      }),
      child: Align(alignment: const Alignment(0, -.54), child: menu),
    );
  }
}

const _beforeSubMenu = HeroMenuDivider<String>(
  variant: HeroSeparatorVariant.thick,
  horizontalInset: -6,
  opacity: .25,
  spaceAbove: 4,
);

const _afterSubMenu = HeroMenuDivider<String>(
  variant: HeroSeparatorVariant.thick,
  horizontalInset: -6,
  opacity: .25,
  spaceBelow: 4,
);

class _PreviewMenuPlacements extends StatefulWidget {
  const _PreviewMenuPlacements();

  @override
  State<_PreviewMenuPlacements> createState() => _PreviewMenuPlacementsState();
}

class _PreviewMenuPlacementsState extends State<_PreviewMenuPlacements> {
  Set<String> _theme = const {'System'};
  Set<String> _channels = const {'Email', 'Push'};

  Widget _menu(
    String label,
    String glyph,
    HeroPopoverPlacement placement,
    double width,
    List<HeroMenuEntry<String>> entries,
  ) => HeroMenu<String>(
    semanticLabel: _previewText(context, label),
    placement: placement,
    width: width,
    entries: entries,
    onAction: (_) {},
    triggerBuilder: (_, open, focus) => HeroButton(
      semanticLabel: _previewText(context, label),
      focusNode: focus,
      isIconOnly: true,
      variant: HeroButtonVariant.secondary,
      onPressed: open,
      child: _glyph(glyph, HeroTheme.of(context).accent, size: 18),
    ),
  );

  Widget _glyph(String name, Color color, {double size = 16}) =>
      _PreviewTintedGlyph('menu-$name', size: size, color: color);

  Widget _profile(HeroTokens tokens) =>
      _menu('Profile', 'person-fill', HeroPopoverPlacement.bottom, 220, [
        const HeroMenuHeader(child: _PlacementProfile()),
        _placementDivider,
        HeroMenuItem(
          value: 'Profile',
          label: _previewText(context, 'View Profile'),
          leading: _glyph('person', tokens.muted),
        ),
        HeroMenuItem(
          value: 'Settings',
          label: _previewText(context, 'Settings'),
          leading: _glyph('lock', tokens.muted),
        ),
        _placementDivider,
        HeroMenuItem(
          value: 'Sign Out',
          label: _previewText(context, 'Sign Out'),
          leading: _glyph('trash', tokens.danger),
          destructive: true,
        ),
      ]);

  Widget _appearance(HeroTokens tokens) =>
      _menu('Appearance', 'palette', HeroPopoverPlacement.right, 180, [
        HeroMenuGroup(
          label: _previewText(context, 'Appearance'),
          selectionMode: HeroMenuSelectionMode.single,
          disallowEmptySelection: true,
          selectedValues: _theme,
          onSelectionChanged: (values) => setState(() => _theme = values),
          entries: [
            for (final theme in ['Light', 'Dark', 'System'])
              HeroMenuItem(
                value: theme,
                label: _previewText(context, theme),
                indicatorAtStart: true,
                selectedIndicator: _PreviewTintedGlyph(
                  'chip-star-fill',
                  size: 14,
                  color: tokens.warning,
                ),
              ),
          ],
        ),
      ]);

  Widget _browse(HeroTokens tokens) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    const topics = [
      ('🎵', 'Music', 'Songs, albums & playlists'),
      ('🎬', 'Movies', 'Trending & new releases'),
      ('📚', 'Books', 'Bestsellers & more'),
      ('🎮', 'Games', 'Popular & top rated'),
    ];
    return _menu('Browse', 'globe', HeroPopoverPlacement.left, 300, [
      HeroMenuGroup(
        label: _previewText(context, 'Browse'),
        labelSpacing: 8,
        spacing: 8,
        entries: [
          for (final (emoji, title, description) in topics)
            HeroMenuItem(
              value: title,
              label: _previewText(context, title),
              description: _previewText(context, description),
              leading: Text(
                emoji,
                style: const TextStyle(fontSize: 20, height: 28 / 20),
              ),
              trailing: Transform.flip(
                flipX: rtl,
                child: _glyph('chevron-right', tokens.muted),
              ),
            ),
        ],
      ),
    ]);
  }

  Widget _notifications() =>
      _menu('Notifications', 'bell', HeroPopoverPlacement.top, 220, [
        HeroMenuItem(
          value: 'Read',
          label: _previewText(context, 'Mark all as read'),
          motion: const HeroMenuItemMotion(highlightColor: Colors.transparent),
        ),
        const HeroMenuDivider(
          variant: HeroSeparatorVariant.thick,
          horizontalInset: -5,
          opacity: .25,
        ),
        HeroMenuItem(
          value: 'Clear',
          label: _previewText(context, 'Clear all'),
          destructive: true,
          motion: const HeroMenuItemMotion(highlightColor: Colors.transparent),
        ),
        const HeroMenuDivider(
          variant: HeroSeparatorVariant.thick,
          horizontalInset: -5,
          opacity: .25,
          spaceBelow: 12,
        ),
        HeroMenuGroup(
          label: _previewText(context, 'Notify via'),
          selectionMode: HeroMenuSelectionMode.multiple,
          selectedValues: _channels,
          onSelectionChanged: (values) => setState(() => _channels = values),
          entries: [
            for (final option in ['Email', 'Push', 'SMS']) ...[
              if (option != 'Email')
                const HeroMenuDivider(
                  horizontalInset: -5,
                  opacity: .75,
                  spaceAbove: 4,
                  spaceBelow: 4,
                ),
              HeroMenuItem(
                value: option,
                label: _previewText(context, option),
                indicatorAtStart: true,
              ),
            ],
          ],
        ),
      ]);

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 32,
      children: [
        _profile(tokens),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [_appearance(tokens), _browse(tokens)],
          ),
        ),
        _notifications(),
      ],
    );
  }
}

const _placementDivider = HeroMenuDivider<String>(
  horizontalInset: 8,
  opacity: .75,
  spaceAbove: 4,
  spaceBelow: 4,
);

class _PlacementProfile extends StatelessWidget {
  const _PlacementProfile();

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        spacing: 12,
        children: [
          const HeroAvatar(
            semanticLabel: 'Emily Chen',
            initials: 'EC',
            size: HeroSize.small,
            image: AssetImage('assets/native/avatar-blue.jpg'),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Emily Chen',
                  style: _previewPlatformLabelStyle(
                    TextStyle(
                      color: tokens.foreground,
                      fontSize: 14,
                      height: 20 / 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  'emily@acme.co',
                  style: _previewPlatformLabelStyle(
                    TextStyle(
                      color: tokens.muted,
                      fontSize: 12,
                      height: 16 / 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
