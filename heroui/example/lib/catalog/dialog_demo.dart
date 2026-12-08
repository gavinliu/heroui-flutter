import 'package:flutter/material.dart';
import 'package:heroui/heroui.dart';

class DialogDemo extends StatefulWidget {
  const DialogDemo({super.key});

  @override
  State<DialogDemo> createState() => _DialogDemoState();
}

class _DialogDemoState extends State<DialogDemo> {
  String _status = 'Draft ready to publish';

  Future<void> _open() async {
    final published = await HeroDialog.show<bool>(
      context,
      title: const Text('Publish draft?'),
      body: const Text('Anyone with the link will be able to read this draft.'),
      closeLabel: 'Close publish dialog',
      footer: Builder(
        builder: (context) => OverflowBar(
          alignment: MainAxisAlignment.end,
          spacing: 8,
          overflowSpacing: 8,
          children: [
            HeroButton(
              variant: HeroButtonVariant.secondary,
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            HeroButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Publish'),
            ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    setState(() {
      _status = switch (published) {
        true => 'Draft published',
        false => 'Publishing canceled',
        null => 'Dialog dismissed',
      };
    });
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      HeroButton(
        key: const ValueKey('catalog-dialog-open'),
        onPressed: _open,
        child: const Text('Open dialog'),
      ),
      const SizedBox(height: 12),
      Semantics(liveRegion: true, child: Text(_status)),
    ],
  );
}
