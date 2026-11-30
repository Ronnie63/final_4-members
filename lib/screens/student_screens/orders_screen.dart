import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/order_model.dart';
import '../../providers/order_provider.dart';
import '../../utils/order_filter.dart';
import '../../widgets/atoms/empty_state.dart';
import '../../widgets/atoms/loading_state.dart';
import '../../widgets/organisms/order_card.dart';
import '../../widgets/organisms/order_filter_bar.dart';
import '../../widgets/organisms/refreshable_stream_body.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  static const _sortOptions = {'latest': 'Latest', 'oldest': 'Oldest'};

  final _searchController = TextEditingController();
  final _cancellingOrders = <String>{};
  String _selectedStatus = 'all';
  String _sortOrder = 'latest';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _cancelOrder(OrderModel order) async {
    if (_cancellingOrders.contains(order.id)) return;
    setState(() => _cancellingOrders.add(order.id));

    try {
      final result = await context.read<OrderProvider>().cancelStudentOrder(
        order,
      );
      if (!mounted) return;

      final message = switch (result) {
        OrderCancellationResult.cancelled => 'Order cancelled.',
        OrderCancellationResult.alreadyReady ||
        OrderCancellationResult.alreadyCompleted => 'the food is already ready cannot be cancelled ask the staff for more inquiry',
        OrderCancellationResult.noLongerCancelable =>
          'This order can no longer be cancelled.',
      };
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Unable to cancel order: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _cancellingOrders.remove(order.id));
    }
  }

  int _compareDates(OrderModel first, OrderModel second) {
    final firstDate = first.createdAt;
    final secondDate = second.createdAt;
    if (firstDate == null) return secondDate == null ? 0 : 1;
    if (secondDate == null) return -1;
    final comparison = firstDate.compareTo(secondDate);
    return _sortOrder == 'latest' ? -comparison : comparison;
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<OrderProvider>();
    final orders =
        OrderFilter.filter(
          orders: provider.orders,
          query: _searchController.text,
          status: _selectedStatus,
        )..sort((first, second) {
          final dateComparison = _compareDates(first, second);
          return dateComparison != 0
              ? dateComparison
              : first.id.compareTo(second.id);
        });

    return RefreshableStreamBody(
      onRefresh: provider.refresh,
      builder: (context, controller) {
        if (provider.loading || provider.error != null) {
          final message = provider.loading
              ? LoadingState(
                  showIndicator: true,
                  message: 'Loading orders...',
                  onRefresh: provider.refresh,
                )
              : EmptyState('Error: ${provider.error}');
          return ListView(
            controller: controller,
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              SizedBox(
                height: MediaQuery.sizeOf(context).height * 0.65,
                child: Center(child: message),
              ),
            ],
          );
        }

        return ListView(
          controller: controller,
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            OrderFilterBar(
              searchController: _searchController,
              onSearchChanged: (_) => setState(() {}),
              selectedStatus: _selectedStatus,
              onStatusChanged: (status) =>
                  setState(() => _selectedStatus = status),
              sortValue: _sortOrder,
              sortOptions: _sortOptions,
              onSortChanged: (sort) => setState(() => _sortOrder = sort),
            ),
            if (orders.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: EmptyState('No orders match your filters.'),
              )
            else
              for (final order in orders)
                OrderCard(order: order, action: _buildCancelAction(order)),
          ],
        );
      },
    );
  }

  Widget? _buildCancelAction(OrderModel order) {
    if (order.status == OrderStatus.cancelled) return null;
    final isCancelling = _cancellingOrders.contains(order.id);
    return TextButton.icon(
      onPressed: isCancelling ? null : () => _cancelOrder(order),
      icon: isCancelling
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.cancel_outlined),
      label: const Text('Cancel order'),
    );
  }
}
