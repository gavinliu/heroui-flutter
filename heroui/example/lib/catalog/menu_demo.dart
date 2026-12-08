import 'package:flutter/material.dart';
import 'package:heroui/heroui.dart';

enum _MenuAction {
  copyLink('Copy link'),
  duplicate('Duplicate'),
  archive('Archive'),
  compact('Compact'),
  comfortable('Comfortable');

  const _MenuAction(this.label);
  final String label;
}

class MenuDemo extends StatefulWidget {
  const MenuDemo({super.key});

  @override
  State<MenuDemo> createState() => _MenuDemoState();
}

class _MenuDemoState extends State<MenuDemo> {
  _MenuAction _density = _MenuAction.comfortable;
  _MenuAction? _lastAction;

  void _dispatch(_MenuAction action) => setState(() {
    _lastAction = action;
    if (action == _MenuAction.compact || action == _MenuAction.comfortable) {
      _density = action;
    }
  });

  Widget _menu(HeroPopoverPresentation presentation, String label) =>
      HeroMenu<_MenuAction>(
        presentation: presentation,
        semanticLabel: 'Workspace actions',
        triggerBuilder: (_, open, focus) => HeroButton(
          key: ValueKey('catalog-menu-${presentation.name}-open'),
          onPressed: open,
          focusNode: focus,
          child: Text(label),
        ),
        onAction: _dispatch,
        entries: [
          const HeroMenuGroup(
            label: 'Actions',
            entries: [
              HeroMenuItem(
                value: _MenuAction.copyLink,
                label: 'Copy link',
                description: 'Share the workspace',
              ),
              HeroMenuItem(value: _MenuAction.duplicate, label: 'Duplicate'),
              HeroMenuItem(
                value: _MenuAction.archive,
                label: 'Archive',
                enabled: false,
              ),
            ],
          ),
          HeroMenuGroup(
            label: 'Preferences',
            showSeparator: true,
            entries: [
              HeroSubMenu(
                label: 'Display density',
                entries: [
                  for (final option in [
                    _MenuAction.compact,
                    _MenuAction.comfortable,
                  ])
                    HeroMenuItem(
                      value: option,
                      label: option.label,
                      selected: _density == option,
                    ),
                ],
              ),
            ],
          ),
        ],
      );

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'Run a workspace command or open Display density to change the selection.',
        style: TextStyle(color: HeroTheme.of(context).muted),
      ),
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          _menu(HeroPopoverPresentation.anchored, 'Open anchored menu'),
          _menu(HeroPopoverPresentation.sheet, 'Open menu as sheet'),
        ],
      ),
      const SizedBox(height: 12),
      Semantics(
        liveRegion: true,
        child: Text('Last action: ${_lastAction?.label ?? 'None'}'),
      ),
      Text('Display density: ${_density.label}'),
    ],
  );
}
