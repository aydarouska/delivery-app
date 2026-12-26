import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_language.dart';
import '../l10n/server_messages.dart';
import '../models/order_status.dart';

/// Renders loading / error / data for an [AsyncValue] with consistent UI.
class AsyncValueView<T> extends StatelessWidget {
  const AsyncValueView({
    super.key,
    required this.value,
    required this.data,
    this.onRetry,
  });

  final AsyncValue<T> value;
  final Widget Function(T data) data;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return value.when(
      data: data,
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) =>
          ErrorView(message: friendlyError(error), onRetry: onRetry),
    );
  }
}

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.message, this.onRetry});
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline,
              size: 56,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: 12),
            Text(
              tr('Something went wrong', 'حصلت مشكلة'),
              style: const TextStyle(fontSize: 18),
            ),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: onRetry,
                child: Text(tr('Try again', 'حاول تاني')),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 72, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 6),
              Text(
                subtitle!,
                style: TextStyle(color: Colors.grey.shade600),
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status});
  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final color = status.color(Theme.of(context).colorScheme);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(status.icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            status.label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Vertical progress timeline of an order.
class OrderTimeline extends StatelessWidget {
  const OrderTimeline({super.key, required this.status});
  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (status == OrderStatus.cancelled) {
      return ListTile(
        leading: Icon(Icons.cancel, color: scheme.error),
        title: Text(tr('Order cancelled', 'تم إلغاء الطلب')),
      );
    }
    final currentIndex = OrderStatus.timeline.indexOf(status);
    return Column(
      children: [
        for (var i = 0; i < OrderStatus.timeline.length; i++)
          _TimelineRow(
            status: OrderStatus.timeline[i],
            done: i <= currentIndex,
            current: i == currentIndex,
            isLast: i == OrderStatus.timeline.length - 1,
          ),
      ],
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({
    required this.status,
    required this.done,
    required this.current,
    required this.isLast,
  });

  final OrderStatus status;
  final bool done;
  final bool current;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = done ? scheme.primary : Colors.grey.shade300;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                child: Icon(
                  done ? Icons.check : status.icon,
                  size: 16,
                  color: done ? scheme.onPrimary : Colors.grey,
                ),
              ),
              if (!isLast) Expanded(child: Container(width: 2, color: color)),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 18),
              child: Text(
                status.label,
                style: TextStyle(
                  fontWeight: current ? FontWeight.w800 : FontWeight.w500,
                  color: done ? null : Colors.grey,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Image with graceful fallback (network images may be missing in seed data).
class NetImage extends StatelessWidget {
  const NetImage({
    super.key,
    required this.url,
    this.height,
    this.width,
    this.radius = 12,
    this.icon = Icons.restaurant,
  });

  final String? url;
  final double? height;
  final double? width;
  final double radius;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      height: height,
      width: width,
      color: Theme.of(context).colorScheme.primaryContainer,
      child: Icon(
        icon,
        size: 36,
        color: Theme.of(context).colorScheme.onPrimaryContainer,
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: (url == null || url!.isEmpty)
          ? placeholder
          : Image.network(
              url!,
              height: height,
              width: width,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => placeholder,
            ),
    );
  }
}

void showSnack(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? Theme.of(context).colorScheme.error : null,
        behavior: SnackBarBehavior.floating,
      ),
    );
}

/// Converts Supabase/Postgres exceptions to a readable message in the current
/// language.
String friendlyError(Object error) {
  final text = error.toString();
  if (text.contains('Invalid login credentials')) {
    return tr('Wrong email or password', 'الإيميل أو الباسورد غلط');
  }
  if (text.contains('User already registered')) {
    return tr('This email is already registered', 'الإيميل ده متسجل قبل كده');
  }
  if (text.contains('SocketException') || text.contains('Failed host')) {
    return tr('No internet connection', 'مفيش اتصال بالإنترنت');
  }
  final match = RegExp(r'message: ([^,]+)').firstMatch(text);
  return translateServerMessage(match?.group(1) ?? text);
}
