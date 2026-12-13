import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import 'android_text_layout.dart';
import 'android_text_scaler.dart';
import 'layout_transition.dart';
import 'theme.dart';

AndroidTextScaler? _androidFieldTextScaler(BuildContext context) {
  if (kIsWeb || Theme.of(context).platform != TargetPlatform.android) {
    return null;
  }
  final media = MediaQuery.maybeOf(context);
  return media == null
      ? null
      : AndroidTextScaler(media.textScaler, media.devicePixelRatio);
}

StrutStyle? _androidFieldStrut(BuildContext context, TextStyle style) {
  final height = style.height;
  if (height == null || height <= 0 || !height.isFinite) return null;
  return StrutStyle.fromTextStyle(
    DefaultTextStyle.of(context).style.merge(style),
    forceStrutHeight: true,
  );
}

Widget _fieldTextPixels(Widget child, double density) => density == 1
    ? child
    : AndroidTextPixelLayout(density: density, child: child);

Widget _fieldCaption(
  BuildContext context,
  String text,
  TextStyle preset,
  TextStyle? override,
) {
  final style = preset.merge(override);
  final scaler = _androidFieldTextScaler(context);
  if (scaler == null) return Text(text, style: style);
  final scaled = scaler.roundStyle(style);
  // Keep custom paint styles in logical units, as for HeroTypography.
  final density = override == null ? scaler.devicePixelRatio : 1.0;
  return _fieldTextPixels(
    Text(
      text,
      style: scaled,
      textScaler: TextScaler.linear(density),
      strutStyle: _androidFieldStrut(context, scaled),
    ),
    density,
  );
}

class HeroLabel extends StatelessWidget {
  const HeroLabel({
    super.key,
    required this.label,
    this.requiredField = false,
    this.invalid = false,
    this.enabled = true,
    this.style,
    this.asteriskStyle,
    this.asteriskTextScaler,
  });

  final String label;
  final bool requiredField, invalid, enabled;
  final TextStyle? style;

  /// Overrides the required marker independently of the rest of the label.
  final TextStyle? asteriskStyle;

  /// Scales the required marker independently of the label's inherited scaler.
  final TextScaler? asteriskTextScaler;

  TextStyle _scaleStyle(TextStyle style, TextScaler? scaler) {
    if (scaler is AndroidTextScaler) return scaler.roundStyle(style);
    final size = style.fontSize;
    return size == null || scaler == null
        ? style
        : style.copyWith(fontSize: scaler.scale(size));
  }

  @override
  Widget build(BuildContext context) {
    final t = HeroTheme.of(context);
    final android = Theme.of(context).platform == TargetPlatform.android;
    final labelStyle = TextStyle(
      color: invalid ? t.danger : t.foreground,
      fontSize: 16,
      height: 1.5,
      fontWeight: android ? FontWeight.w400 : FontWeight.w500,
      letterSpacing: 0,
    ).merge(style);
    final markerStyle = TextStyle(
      color: enabled ? t.danger : t.muted,
      fontSize: 18,
      height: 24 / 18,
      fontWeight: FontWeight.w400,
    ).merge(asteriskStyle);
    final androidScaler = _androidFieldTextScaler(context);
    final markerOverride = requiredField ? asteriskTextScaler : null;
    final labelScaler =
        androidScaler ??
        (markerOverride == null
            ? null
            : MediaQuery.maybeTextScalerOf(context) ?? TextScaler.noScaling);
    final markerScaler = markerOverride == null
        ? androidScaler
        : androidScaler == null
        ? markerOverride
        : AndroidTextScaler(markerOverride, androidScaler.devicePixelRatio);
    final scaledLabel = _scaleStyle(labelStyle, labelScaler);
    final scaledMarker = _scaleStyle(markerStyle, markerScaler);
    final labelHeight = (scaledLabel.fontSize ?? 0) * (scaledLabel.height ?? 0);
    final markerHeight =
        (scaledMarker.fontSize ?? 0) * (scaledMarker.height ?? 0);
    final fixedIosLineHeight =
        !kIsWeb &&
        Theme.of(context).platform == TargetPlatform.iOS &&
        markerOverride != null &&
        labelHeight > 0 &&
        markerHeight > labelHeight;
    final density = style == null && (!requiredField || asteriskStyle == null)
        ? androidScaler?.devicePixelRatio ?? 1.0
        : 1.0;
    final strut = fixedIosLineHeight
        // UIKit uses the outer label's line height for the whole paragraph.
        ? StrutStyle.fromTextStyle(scaledLabel, forceStrutHeight: true)
        : androidScaler != null &&
              (!requiredField || markerHeight <= labelHeight)
        ? _androidFieldStrut(context, scaledLabel)
        : null;
    final text = Text.rich(
      TextSpan(
        text: label,
        children: [
          if (requiredField) TextSpan(text: ' *', style: scaledMarker),
        ],
      ),
      style: scaledLabel,
      textScaler: labelScaler == null ? null : TextScaler.linear(density),
      strutStyle: strut,
    );
    final content = _fieldTextPixels(text, density);
    return enabled ? content : Opacity(opacity: .5, child: content);
  }
}

/// A single transition for a description or validation message.
@immutable
class HeroFieldCaptionTransition {
  const HeroFieldCaptionTransition({
    required this.duration,
    this.delay = Duration.zero,
    this.curve = Curves.easeOut,
    this.offset,
    this.builder,
  });

  final Duration duration, delay;
  final Curve curve;

  /// The start of an entrance or the destination of an exit.
  final Offset? offset;

  /// Replaces the default fade. Progress goes from zero to one on entry and
  /// from one to zero on exit.
  final Widget Function(
    BuildContext context,
    Animation<double> progress,
    Widget child,
  )?
  builder;
}

class HeroDescription extends StatelessWidget {
  const HeroDescription(
    this.text, {
    super.key,
    this.style,
    this.enabled = true,
    this.invalid = false,
    this.hideOnInvalid = false,
    this.animate = true,
    this.enterTransition,
    this.exitTransition,
    this.padding,
  });

  final String text;
  final TextStyle? style;
  final bool enabled, invalid;

  /// Removes this description from the layout and accessibility tree while invalid.
  final bool hideOnInvalid;

  /// Fades the description in and out when [hideOnInvalid] is enabled.
  final bool animate;

  /// Motion applied when [hideOnInvalid] adds or removes the description.
  final HeroFieldCaptionTransition? enterTransition, exitTransition;

  /// Insets that are present only while the description occupies space.
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    Widget caption = _fieldCaption(
      context,
      text,
      TextStyle(
        color: invalid ? tokens.danger : tokens.muted,
        fontSize: 14,
        height: 20 / 14,
        letterSpacing: 0,
      ),
      style,
    );
    if (!enabled) caption = Opacity(opacity: .5, child: caption);
    if (padding case final insets?) {
      caption = Padding(padding: insets, child: caption);
    }
    if (!hideOnInvalid) return caption;
    final enter = enterTransition;
    final exit = exitTransition;
    return LayoutTransition(
      animate: animate,
      animateOnMount: true,
      enterDelay: enter?.delay ?? Duration.zero,
      enterDuration: enter?.duration ?? const Duration(milliseconds: 150),
      enterCurve: enter?.curve ?? Curves.easeOut,
      enterOffset: enter?.offset ?? Offset.zero,
      enterBuilder: enter?.builder,
      exitDelay: exit?.delay ?? Duration.zero,
      exitDuration: exit?.duration ?? const Duration(milliseconds: 150),
      exitCurve: exit?.curve ?? Curves.easeOut,
      exitOffset: exit?.offset,
      exitBuilder: exit?.builder,
      child: invalid ? null : caption,
    );
  }
}

class HeroFieldError extends StatelessWidget {
  const HeroFieldError(
    this.text, {
    super.key,
    this.visible = true,
    this.style,
    this.leading,
    this.animate = true,
    this.enterDelay = Duration.zero,
    this.enterDuration = const Duration(milliseconds: 150),
    this.enterCurve = Curves.easeOut,
    this.enterOffset = Offset.zero,
    this.enterTransition,
    this.exitTransition,
    this.padding,
    this.retainLayoutOnExit = false,
  }) : _child = null;

  /// Displays a custom message, including its decoration, as a single error.
  const HeroFieldError.custom({
    super.key,
    required Widget child,
    this.visible = true,
    this.animate = true,
    this.enterDelay = Duration.zero,
    this.enterDuration = const Duration(milliseconds: 150),
    this.enterCurve = Curves.easeOut,
    this.enterOffset = Offset.zero,
    this.enterTransition,
    this.exitTransition,
    this.padding,
    this.retainLayoutOnExit = false,
  }) : text = '',
       style = null,
       leading = null,
       _child = child;

  final String text;
  final bool visible;
  final bool animate;
  final TextStyle? style;
  final Widget? leading;
  final Widget? _child;

  /// Time the message stays transparent before its entrance begins.
  final Duration enterDelay;
  final Duration enterDuration;
  final Curve enterCurve;

  /// The pixel offset the error slides from while fading in.
  final Offset enterOffset;

  /// Optional entrance and exit motion. The entrance overrides the individual
  /// [enterDuration], [enterCurve], [enterDelay], and [enterOffset] settings.
  final HeroFieldCaptionTransition? enterTransition, exitTransition;

  /// Insets that appear with the validation message.
  final EdgeInsetsGeometry? padding;

  /// Keeps the message's space until the exit animation finishes.
  final bool retainLayoutOnExit;

  @override
  Widget build(BuildContext context) {
    final label = _fieldCaption(
      context,
      text,
      TextStyle(
        color: HeroTheme.of(context).danger,
        fontSize: 14,
        height: 20 / 14,
        letterSpacing: 0,
      ),
      style,
    );
    Widget? next;
    if (visible) {
      final message =
          _child ??
          (leading == null
              ? label
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 8,
                  children: [
                    ExcludeSemantics(child: leading!),
                    Flexible(child: label),
                  ],
                ));
      next = Padding(
        padding: padding ?? EdgeInsets.zero,
        child: Semantics(container: true, liveRegion: true, child: message),
      );
    }
    final enter = enterTransition;
    final exit = exitTransition;
    return LayoutTransition(
      animate: animate,
      animateOnMount: true,
      enterDelay: enter?.delay ?? enterDelay,
      enterDuration: enter?.duration ?? enterDuration,
      enterCurve: enter?.curve ?? enterCurve,
      enterOffset: enter == null ? enterOffset : enter.offset ?? Offset.zero,
      enterBuilder: enter?.builder,
      exitDelay: exit?.delay ?? Duration.zero,
      exitDuration: exit?.duration ?? const Duration(milliseconds: 100),
      exitCurve: exit?.curve ?? Curves.easeOut,
      exitOffset: exit?.offset,
      exitBuilder: exit?.builder,
      retainLayoutOnExit: retainLayoutOnExit,
      child: next,
    );
  }
}
