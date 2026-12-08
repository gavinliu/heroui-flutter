import 'package:flutter/material.dart';
import 'package:heroui/heroui.dart';

class HeroTagGroupDemo extends StatefulWidget {
  const HeroTagGroupDemo({super.key});

  @override
  State<HeroTagGroupDemo> createState() => _HeroTagGroupDemoState();
}

class _HeroTagGroupDemoState extends State<HeroTagGroupDemo> {
  static const _original = [
    HeroTagItem(value: 'design', label: 'Design'),
    HeroTagItem(value: 'development', label: 'Development'),
    HeroTagItem(value: 'testing', label: 'Testing'),
  ];
  String? _window = 'week';
  var _topics = [..._original];
  var _selectedTopics = {'design', 'testing'};

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Single selection',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 4),
        Text(
          'Choose a date range. Custom dates are unavailable.',
          style: TextStyle(color: tokens.muted),
        ),
        const SizedBox(height: 8),
        HeroTagGroup<String>(
          semanticLabel: 'Date range',
          items: const [
            HeroTagItem(value: 'today', label: 'Today'),
            HeroTagItem(value: 'week', label: 'This week'),
            HeroTagItem(value: 'month', label: 'This month'),
            HeroTagItem(value: 'custom', label: 'Custom range', enabled: false),
          ],
          selectionMode: HeroTagSelectionMode.single,
          selectedValues: {?_window},
          onSelectionChanged: (values) =>
              setState(() => _window = values.firstOrNull),
        ),
        const SizedBox(height: 24),
        const Text(
          'Multiple selection and removal',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 4),
        Text(
          'Choose any topics, or use the close buttons to remove them.',
          style: TextStyle(color: tokens.muted),
        ),
        const SizedBox(height: 8),
        HeroTagGroup<String>(
          semanticLabel: 'Project topics',
          items: _topics,
          selectionMode: HeroTagSelectionMode.multiple,
          selectedValues: _selectedTopics,
          onSelectionChanged: (values) =>
              setState(() => _selectedTopics = values),
          onRemove: (value) => setState(() {
            _topics.removeWhere((topic) => topic.value == value);
            _selectedTopics = {..._selectedTopics}..remove(value);
          }),
          emptyState: Text(
            'No topics left. Restore topics to start again.',
            style: TextStyle(color: tokens.muted),
          ),
        ),
        const SizedBox(height: 8),
        HeroButton(
          onPressed: () => setState(() {
            _topics = [..._original];
            _selectedTopics = {'design', 'testing'};
          }),
          child: const Text('Restore topics'),
        ),
      ],
    );
  }
}
