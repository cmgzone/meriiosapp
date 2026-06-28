import 'package:flutter/material.dart';
import '../config/app_colors.dart';
import 'empty_state.dart';

/// Shows a spinner while [future] is pending, an error view if it fails,
/// and [builder] with data on success. Reduces boilerplate in screens.
class FutureStateView<T> extends StatelessWidget {
  final Future<T> future;
  final Widget Function(T data) builder;
  final IconData emptyIcon;
  final String emptyTitle;
  final String? emptyMessage;
  final T? emptyValue;

  /// When [emptyValue] is non-null and the data equals it, an empty state
  /// is shown instead of [builder].
  const FutureStateView({
    super.key,
    required this.future,
    required this.builder,
    this.emptyIcon = Icons.inbox_outlined,
    this.emptyTitle = 'Nothing here yet',
    this.emptyMessage,
    this.emptyValue,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T>(
      future: future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return Center(
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: context.appPrimary,
            ),
          );
        }
        if (snap.hasError) {
          return EmptyState(
            icon: Icons.cloud_off_outlined,
            title: 'Something went wrong',
            message: _friendlyError(snap.error),
          );
        }
        final data = snap.data;
        if (emptyValue != null && data == emptyValue) {
          return EmptyState(
            icon: emptyIcon,
            title: emptyTitle,
            message: emptyMessage,
          );
        }
        return builder(data as T);
      },
    );
  }

  String _friendlyError(Object? error) {
    final msg = error.toString();
    if (msg.startsWith('Exception: ')) return msg.substring(11);
    return msg;
  }
}
