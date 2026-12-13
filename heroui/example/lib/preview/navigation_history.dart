part of '../main.dart';

typedef _PreviewHistoryEntry = ({int id, Route<dynamic> route});
typedef _PreviewHistoryChoice = ({int id, String title});

class _PreviewNavigationHistory extends NavigatorObserver {
  final entries = ValueNotifier<List<_PreviewHistoryEntry>>(const []);
  int _nextId = 0;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    entries.value = [...entries.value, (id: _nextId++, route: route)];
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    didRemove(route, previousRoute);
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    entries.value = [
      for (final entry in entries.value)
        if (entry.route != route) entry,
    ];
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    entries.value = [
      for (final entry in entries.value)
        if (entry.route != oldRoute)
          entry
        else if (newRoute != null)
          (id: _nextId++, route: newRoute),
    ];
  }

  Iterable<_PreviewHistoryEntry> pagesBefore(Route<dynamic>? source) {
    final stack = entries.value;
    final index = stack.indexWhere((entry) => entry.route == source);
    if (index <= 0) return const [];
    return stack
        .take(index)
        .toList()
        .reversed
        .where((entry) => entry.route is PageRoute && entry.route.isActive);
  }

  void select(Route<dynamic>? source, int id) {
    if (source == null || !source.isCurrent) return;
    for (final entry in pagesBefore(source)) {
      if (entry.id == id) {
        source.navigator!.popUntil((route) => route == entry.route);
        return;
      }
    }
  }
}
