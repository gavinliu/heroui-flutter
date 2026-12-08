// Keep the Flutter SDK import for compatibility with Flutter 3.32.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'close_button.dart';
import 'theme.dart';

/// A centered modal with a named title, body, optional footer and close button.
///
/// The initiating [HeroTheme] is captured when the dialog is opened. Dialogs
/// use the nearest [Navigator]; actions may pop it from a [Builder] in the
/// dialog to return a typed result.
abstract final class HeroDialog {
  /// Opens a modal and completes with the result passed to [Navigator.pop].
  ///
  /// [initialFocus] can name a focus node owned by a control in this dialog.
  /// If omitted or unattached, the close button receives initial focus.
  ///
  /// When [dismissible] is false, outside taps and Escape do not dismiss it.
  /// The close button, explicit actions and platform back remain available.
  static Future<T?> show<T>(
    BuildContext context, {
    required Widget title,
    required Widget body,
    Widget? footer,
    FocusNode? initialFocus,
    bool dismissible = true,
    String closeLabel = 'Close',
  }) => Navigator.of(context).push(
    route<T>(
      context,
      title: title,
      body: body,
      footer: footer,
      initialFocus: initialFocus,
      dismissible: dismissible,
      closeLabel: closeLabel,
    ),
  );

  /// Creates the same modal route as [show], without pushing it.
  ///
  /// Use this when the caller needs to track or remove its own route. Push
  /// it on the nearest [Navigator] for the supplied context, or the root
  /// navigator when [useRootNavigator] is true.
  static DialogRoute<T> route<T>(
    BuildContext context, {
    required Widget title,
    required Widget body,
    Widget? footer,
    FocusNode? initialFocus,
    bool dismissible = true,
    String closeLabel = 'Close',
    bool useRootNavigator = false,
  }) {
    final tokens = HeroTheme.of(context);
    final brightness = HeroTheme.brightnessOf(context);
    final direction = Directionality.of(context);
    final localizations =
        Localizations.of<MaterialLocalizations>(
          context,
          MaterialLocalizations,
        ) ??
        const DefaultMaterialLocalizations();
    return DialogRoute<T>(
      context: context,
      themes: InheritedTheme.capture(
        from: context,
        to: Navigator.of(context, rootNavigator: useRootNavigator).context,
      ),
      requestFocus: true,
      traversalEdgeBehavior: TraversalEdgeBehavior.closedLoop,
      barrierLabel: localizations.modalBarrierDismissLabel,
      barrierDismissible: dismissible,
      barrierColor: const Color(0x33000000),
      builder: (_) => HeroTheme(
        mode: brightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
        light: tokens,
        dark: tokens,
        child: Directionality(
          textDirection: direction,
          child: _DialogPanel(
            title: title,
            body: body,
            footer: footer,
            initialFocus: initialFocus,
            closeLabel: closeLabel,
          ),
        ),
      ),
    );
  }
}

class _DialogPanel extends StatefulWidget {
  const _DialogPanel({
    required this.title,
    required this.body,
    required this.footer,
    required this.initialFocus,
    required this.closeLabel,
  });

  final Widget title;
  final Widget body;
  final Widget? footer;
  final FocusNode? initialFocus;
  final String closeLabel;

  @override
  State<_DialogPanel> createState() => _DialogPanelState();
}

class _DialogPanelState extends State<_DialogPanel> {
  final _closeFocus = FocusNode(debugLabel: 'HeroDialog close');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? false)) return;
      final scope = FocusScope.of(context);
      final requested = widget.initialFocus;
      final attached =
          requested != null &&
          requested.context != null &&
          requested.ancestors.contains(scope) &&
          requested.canRequestFocus;
      if (attached) {
        requested.requestFocus();
      } else if (_closeFocus.context != null) {
        scope.autofocus(_closeFocus);
      }
    });
  }

  @override
  void dispose() {
    _closeFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = HeroTheme.of(context);
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      backgroundColor: t.overlay,
      surfaceTintColor: Colors.transparent,
      elevation: 8,
      shadowColor: Colors.black26,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(t.surfaceRadius),
      ),
      child: SizedBox(
        width: 400,
        child: HeroControlScope(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Semantics(
                          container: true,
                          header: true,
                          namesRoute: true,
                          child: DefaultTextStyle.merge(
                            style: TextStyle(
                              fontSize: 18,
                              height: 1.3,
                              fontWeight: FontWeight.w500,
                              color: t.foreground,
                            ),
                            child: widget.title,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    HeroCloseButton(
                      semanticLabel: widget.closeLabel,
                      focusNode: _closeFocus,
                      onPressed: () {
                        if (ModalRoute.of(context)?.isCurrent ?? false) {
                          Navigator.of(context).pop();
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                DefaultTextStyle.merge(
                  style: TextStyle(fontSize: 16, height: 1.5, color: t.muted),
                  child: widget.body,
                ),
                if (widget.footer case final footer?) ...[
                  const SizedBox(height: 16),
                  footer,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
