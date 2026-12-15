import 'package:flutter/material.dart';
import 'package:heroui/heroui.dart';

void main() => runApp(const ProfileApp());

class ProfileApp extends StatelessWidget {
  const ProfileApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.light(),
      darkTheme: ThemeData.dark(),
      home: const HeroTheme(
        mode: ThemeMode.system,
        child: Scaffold(
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(24),
                child: SizedBox(width: 400, child: ProfileCard()),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ProfileCard extends StatefulWidget {
  const ProfileCard({super.key});

  @override
  State<ProfileCard> createState() => _ProfileCardState();
}

class _ProfileCardState extends State<ProfileCard> {
  String _name = '';

  @override
  Widget build(BuildContext context) {
    return HeroCard(
      header: const HeroCardTitle('Profile'),
      footer: HeroDialog(
        triggerBuilder: (context, open) => HeroButton(
          onPressed: _name.isEmpty ? null : open,
          child: const Text('Preview'),
        ),
        builder: (context, close) => HeroCard(
          footer: HeroButton(onPressed: close, child: const Text('Close')),
          child: HeroCardTitle('Hello, $_name!'),
        ),
      ),
      child: HeroTextField(
        label: 'Display name',
        placeholder: 'Alex Rivera',
        onChanged: (value) => setState(() => _name = value.trim()),
      ),
    );
  }
}
