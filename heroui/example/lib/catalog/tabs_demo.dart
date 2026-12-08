import 'package:flutter/material.dart';
import 'package:heroui/heroui.dart';

enum _ProjectTab { summary, activity, archive }

enum _PlanTab { monthly, yearly }

class HeroTabsDemo extends StatefulWidget {
  const HeroTabsDemo({super.key});

  @override
  State<HeroTabsDemo> createState() => _HeroTabsDemoState();
}

class _HeroTabsDemoState extends State<HeroTabsDemo> {
  var _project = _ProjectTab.summary;
  var _plan = _PlanTab.monthly;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HeroTabs<_ProjectTab>(
          semanticLabel: 'Project views',
          value: _project,
          onChanged: (value) => setState(() => _project = value),
          items: const [
            HeroTab(
              value: _ProjectTab.summary,
              label: 'Overview',
              panel: Text('The project has three open milestones.'),
            ),
            HeroTab(
              value: _ProjectTab.activity,
              label: 'Activity',
              panel: Text('Two teammates updated the project today.'),
            ),
            HeroTab(
              value: _ProjectTab.archive,
              label: 'Archive',
              enabled: false,
              panel: Text('Previously completed milestones.'),
            ),
          ],
        ),
        const SizedBox(height: 24),
        HeroTabs<_PlanTab>(
          semanticLabel: 'Billing period',
          variant: HeroTabsVariant.secondary,
          value: _plan,
          onChanged: (value) => setState(() => _plan = value),
          items: const [
            HeroTab(
              value: _PlanTab.monthly,
              label: 'Monthly',
              panel: Text('Your plan renews every month.'),
            ),
            HeroTab(
              value: _PlanTab.yearly,
              label: 'Yearly',
              panel: Text('Your plan renews once a year.'),
            ),
          ],
        ),
      ],
    );
  }
}
