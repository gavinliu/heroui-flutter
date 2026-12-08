import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/heroui.dart';

void main() {
  testWidgets('a missing portrait uses initials with a single full name', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(
          child: HeroAvatar(semanticLabel: 'Avery Rivera', initials: 'AR'),
        ),
      ),
    );

    expect(find.text('AR'), findsOneWidget);
    expect(find.bySemanticsLabel('Avery Rivera'), findsOneWidget);
    expect(find.bySemanticsLabel('AR'), findsNothing);
  });

  testWidgets('loading and broken portraits keep the named fallback', (
    tester,
  ) async {
    final broken = MemoryImage(base64Decode('bm90IGEgcG9ydHJhaXQ='));
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: HeroAvatar(semanticLabel: 'Morgan Lee', image: broken),
        ),
      ),
    );
    final avatar = find.byType(HeroAvatar);
    expect(find.text('ML'), findsOneWidget);

    Object? loadError;
    await tester.runAsync(
      () => precacheImage(
        broken,
        tester.element(avatar),
        onError: (error, _) => loadError = error,
      ),
    );
    await tester.pumpAndSettle();
    expect(loadError, isNotNull);
    expect(find.text('ML'), findsOneWidget);
    expect(find.bySemanticsLabel('Morgan Lee'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('decoded portraits replace fallback without losing identity', (
    tester,
  ) async {
    final portrait = MemoryImage(
      base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAIAAAACCAIAAAD91JpzAAAAFklEQVR4nGNclBfKwMDAxMDAwMDAAAARMwFpHm+QNgAAAABJRU5ErkJggg==',
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: HeroAvatar(
            semanticLabel: 'Alex Rivera',
            image: portrait,
            size: HeroSize.small,
          ),
        ),
      ),
    );
    final avatar = find.byType(HeroAvatar);
    final originalSize = tester.getSize(avatar);
    await tester.runAsync(
      () => precacheImage(portrait, tester.element(avatar)),
    );
    await tester.pumpAndSettle();
    expect(find.text('AR'), findsNothing);
    expect(tester.getSize(avatar), originalSize);
    expect(find.bySemanticsLabel('Alex Rivera'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
