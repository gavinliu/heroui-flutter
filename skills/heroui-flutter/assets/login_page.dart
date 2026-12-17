import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:heroui/heroui.dart';

/// The host app owns authentication and navigation.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key, required this.signIn, required this.onSignedIn});

  final Future<bool> Function(String email, String password) signIn;
  final VoidCallback onSignedIn;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _passwordFocus = FocusNode();
  Key _passwordFieldKey = UniqueKey();
  bool _hidden = true;
  bool _busy = false;
  bool _validateEdits = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  void _edited(String _) {
    if (_error != null) setState(() => _error = null);
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (!_form.currentState!.validate()) {
      setState(() => _validateEdits = true);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _hidden = true;
      _validateEdits = false;
      _error = null;
    });
    bool accepted;
    try {
      accepted = await widget.signIn(_email.text.trim(), _password.text);
    } on Exception {
      if (mounted) setState(() => _error = '暂时无法登录，请稍后重试');
      return;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (!mounted) return;
    if (!accepted) {
      setState(() => _error = '邮箱或密码错误');
      return;
    }
    _password.clear();
    // Replace the Web accessibility input, which can retain its old value until focus.
    setState(() => _passwordFieldKey = UniqueKey());
    widget.onSignedIn();
  }

  Widget _fields(BuildContext context) {
    final textStyle = Theme.of(context).textTheme.bodyMedium;
    return HeroCard(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _form,
        autovalidateMode: _validateEdits
            ? AutovalidateMode.onUserInteraction
            : AutovalidateMode.disabled,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const HeroLabel(label: '邮箱'),
            const SizedBox(height: 8),
            HeroInputGroup(
              controller: _email,
              semanticLabel: '邮箱',
              placeholder: 'you@example.com',
              leading: const Icon(Icons.mail_outline),
              leadingDecorative: true,
              enabled: !_busy,
              autocorrect: false,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              onSubmitted: (_) => _passwordFocus.requestFocus(),
              onChanged: _edited,
              validator: (value) =>
                  (value ?? '').trim().isEmpty ? '请输入邮箱' : null,
            ),
            const SizedBox(height: 16),
            const HeroLabel(label: '密码'),
            const SizedBox(height: 8),
            HeroInputGroup(
              key: _passwordFieldKey,
              controller: _password,
              focusNode: _passwordFocus,
              semanticLabel: '密码',
              leading: const Icon(Icons.lock_outline),
              leadingDecorative: true,
              trailingConstraints: const BoxConstraints(minWidth: 48),
              trailing: HeroButton(
                variant: HeroButtonVariant.ghost,
                isIconOnly: true,
                semanticLabel: _hidden ? '显示密码' : '隐藏密码',
                onPressed: _busy
                    ? null
                    : () => setState(() => _hidden = !_hidden),
                child: Icon(_hidden ? Icons.visibility : Icons.visibility_off),
              ),
              enabled: !_busy,
              obscureText: _hidden,
              autocorrect: false,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
              onChanged: _edited,
              validator: (value) => (value ?? '').isEmpty ? '请输入密码' : null,
            ),
            if (_error != null) ...[
              const SizedBox(height: 16),
              HeroAlert(status: HeroAlertStatus.error, title: _error!),
            ],
            const SizedBox(height: 24),
            HeroButton(
              fullWidth: true,
              isLoading: _busy,
              onPressed: _busy ? null : _submit,
              child: Text(
                _busy ? '登录中…' : '登录',
                style: TextStyle(
                  fontFamily: textStyle?.fontFamily,
                  fontFamilyFallback: textStyle?.fontFamilyFallback,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: HeroTheme.of(context).background,
      body: SafeArea(
        minimum: const EdgeInsets.all(20),
        child: LayoutBuilder(
          builder: (context, box) {
            final wide = box.maxWidth >= 720;
            final available = wide ? (box.maxWidth - 32) / 2 : box.maxWidth;
            final width = math.min(420.0, available);
            return SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight),
                child: Center(
                  child: Flex(
                    direction: wide ? Axis.horizontal : Axis.vertical,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: width,
                        child: const HeroTypography.heading('欢迎回来'),
                      ),
                      const SizedBox(width: 32, height: 24),
                      SizedBox(width: width, child: _fields(context)),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
