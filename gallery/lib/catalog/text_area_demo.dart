import 'package:flutter/material.dart';
import 'package:heroui/heroui.dart';

class TextAreaDemo extends StatefulWidget {
  const TextAreaDemo({super.key});

  @override
  State<TextAreaDemo> createState() => _TextAreaDemoState();
}

class _TextAreaDemoState extends State<TextAreaDemo> {
  final _form = GlobalKey<FormState>();
  final _focus = FocusNode();
  bool _checked = false;
  bool _invalid = false;

  static String? _validate(String? value) {
    final lines = (value ?? '').split('\n');
    return lines.where((line) => line.trim().isNotEmpty).length < 2
        ? 'Write at least two non-empty lines.'
        : null;
  }

  void _check() {
    final invalid = !_form.currentState!.validate();
    setState(() {
      _checked = true;
      _invalid = invalid;
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 440),
      child: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ExcludeSemantics(
              child: TextFieldTapRegion(
                child: GestureDetector(
                  onTap: _focus.requestFocus,
                  child: HeroLabel(
                    label: 'Release notes',
                    requiredField: true,
                    invalid: _invalid,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            HeroTextArea(
              semanticLabel: 'Release notes *',
              requiredField: true,
              focusNode: _focus,
              initialValue: 'Improved keyboard navigation.',
              description: 'Press Enter or Return to start a new line.',
              validator: _validate,
              onChanged: (_) {
                if (_checked) _check();
              },
            ),
            const SizedBox(height: 12),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: HeroButton(
                onPressed: _check,
                child: const Text('Check notes'),
              ),
            ),
            const SizedBox(height: 20),
            const ExcludeSemantics(
              child: HeroLabel(label: 'Published example'),
            ),
            const SizedBox(height: 6),
            const HeroTextArea(
              semanticLabel: 'Published example',
              initialValue: 'Improved keyboard navigation.\nAdded dark mode.',
              readOnly: true,
              variant: HeroFieldVariant.secondary,
              minLines: 2,
              maxLines: 2,
            ),
          ],
        ),
      ),
    );
  }
}
