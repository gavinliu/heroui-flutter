import 'package:flutter/material.dart';
import 'package:heroui/heroui.dart';

class InputGroupDemo extends StatefulWidget {
  const InputGroupDemo({super.key});

  @override
  State<InputGroupDemo> createState() => _InputGroupDemoState();
}

class _InputGroupDemoState extends State<InputGroupDemo> {
  bool _visible = false;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 440),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const ExcludeSemantics(child: HeroLabel(label: 'Password')),
        const SizedBox(height: 6),
        HeroInputGroup(
          semanticLabel: 'Password',
          placeholder: 'Enter a password',
          description: 'Use the eye button to show or hide your entry.',
          obscureText: !_visible,
          leading: const Icon(Icons.lock_outline),
          leadingDecorative: true,
          trailing: HeroPressableFeedback(
            semanticLabel: _visible ? 'Hide password' : 'Show password',
            onPressed: () => setState(() => _visible = !_visible),
            style: const ButtonStyle(
              fixedSize: WidgetStatePropertyAll(Size.square(48)),
              padding: WidgetStatePropertyAll(EdgeInsets.zero),
            ),
            child: Icon(_visible ? Icons.visibility_off : Icons.visibility),
          ),
        ),
      ],
    ),
  );
}

class SearchFieldDemo extends StatefulWidget {
  const SearchFieldDemo({super.key});

  @override
  State<SearchFieldDemo> createState() => _SearchFieldDemoState();
}

class _SearchFieldDemoState extends State<SearchFieldDemo> {
  static const _products = ['Desk lamp', 'Notebook', 'Canvas bag', 'Pen set'];
  String _query = '';
  String? _submittedQuery;

  @override
  Widget build(BuildContext context) {
    final matches = _products.where(
      (item) => item.toLowerCase().contains(_query.trim().toLowerCase()),
    );
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 440),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ExcludeSemantics(child: HeroLabel(label: 'Products')),
          const SizedBox(height: 6),
          HeroSearchField(
            semanticLabel: 'Search products',
            placeholder: 'Find a product…',
            description:
                'Type to filter, or activate the search icon to submit.',
            onChanged: (value) => setState(() {
              _query = value;
              _submittedQuery = null;
            }),
            onSubmitted: (value) => setState(() => _submittedQuery = value),
          ),
          const SizedBox(height: 12),
          if (_submittedQuery case final query?)
            Text(
              query.isEmpty
                  ? 'Submitted an empty search.'
                  : 'Submitted: $query',
            ),
          if (matches.isEmpty)
            const Text('No matching products.')
          else
            for (final item in matches) Text(item),
        ],
      ),
    );
  }
}
