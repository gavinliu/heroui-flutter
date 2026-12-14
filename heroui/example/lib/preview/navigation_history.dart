part of '../main.dart';

typedef _PreviewHistoryEntry = ({int id, Route<dynamic> route});

class _PreviewNavigationHistory extends NavigatorObserver {
  final _entries = <_PreviewHistoryEntry>[];
  int _nextId = 0;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _entries.add((id: _nextId++, route: route));
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    didRemove(route, previousRoute);
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _entries.removeWhere((entry) => entry.route == route);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    final index = _entries.indexWhere((entry) => entry.route == oldRoute);
    if (index == -1) return;
    if (newRoute == null) {
      _entries.removeAt(index);
    } else {
      _entries[index] = (id: _nextId++, route: newRoute);
    }
  }

  Iterable<_PreviewHistoryEntry> pagesBefore(Route<dynamic>? source) {
    final index = _entries.indexWhere((entry) => entry.route == source);
    if (index <= 0) return const [];
    return _entries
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
