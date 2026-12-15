import 'package:flutter/material.dart';
import 'package:heroui/heroui.dart';

/// Standalone scrollable sheet with two rest positions and a keyboard editor.
class BottomSheetDemo extends StatefulWidget {
  const BottomSheetDemo({super.key});

  @override
  State<BottomSheetDemo> createState() => _BottomSheetDemoState();
}

class _BottomSheetDemoState extends State<BottomSheetDemo> {
  final _trigger = FocusNode();
  String? _result;

  @override
  void dispose() {
    _trigger.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    final result = await HeroBottomSheet.show<String>(
      context,
      semanticLabel: 'Edit playlist',
      detents: const [0.55, 0.9],
      returnFocus: _trigger,
      header: Builder(
        builder: (context) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 12, 12),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Edit playlist',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
                ),
              ),
              HeroCloseButton(
                key: const ValueKey('catalog-sheet-close'),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
        ),
      ),
      builder: (context, controller) => ListView(
        controller: controller,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
        children: [
          const HeroInput(placeholder: 'Playlist name'),
          const SizedBox(height: 12),
          for (var i = 1; i <= 24; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text('Track ${i.toString().padLeft(2, '0')}'),
            ),
        ],
      ),
      footer: Builder(
        builder: (context) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: HeroButton(
            onPressed: () => Navigator.pop(context, 'Playlist saved'),
            fullWidth: true,
            child: const Text('Save playlist'),
          ),
        ),
      ),
    );
    if (mounted) setState(() => _result = result ?? 'Sheet dismissed');
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'Drag the handle to resize. Scroll the tracks, or tap the playlist name to open the keyboard.',
        style: TextStyle(color: HeroTheme.of(context).muted),
      ),
      const SizedBox(height: 12),
      HeroButton(
        key: const ValueKey('catalog-sheet-open'),
        focusNode: _trigger,
        onPressed: _open,
        child: const Text('Open bottom sheet'),
      ),
      if (_result != null) ...[const SizedBox(height: 12), Text(_result!)],
    ],
  );
}
