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

class StaffOrdersScreen extends StatefulWidget {
  const StaffOrdersScreen({super.key});

  @override
  State<StaffOrdersScreen> createState() => _StaffOrdersScreenState();
}

class _StaffOrdersScreenState extends State<StaffOrdersScreen> {
  static const _sortOptions = {
    'studentAscending': 'Student name (A to Z)',
    'studentDescending': 'Student name (Z to A)',
    'latestDate': 'Latest date',
    'oldestDate': 'Oldest date',
  };

  final _searchController = TextEditingController();
  final _markingPaidOrders = <String>{};
  String _selectedStatus = 'all';
  String _sortOrder = 'studentAscending';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  int _compareOrders(OrderModel first, OrderModel second) {
    final comparison = switch (_sortOrder) {
      'studentAscending' => first.customerName.toLowerCase().compareTo(
        second.customerName.toLowerCase(),
      ),
      'studentDescending' => second.customerName.toLowerCase().compareTo(
        first.customerName.toLowerCase(),
      ),
      'latestDate' => _compareDates(first.createdAt, second.createdAt, true),
      'oldestDate' => _compareDates(first.createdAt, second.createdAt, false),
      _ => 0,
    };
    if (comparison != 0) return comparison;
    if (_sortOrder == 'latestDate' || _sortOrder == 'oldestDate') {
      return first.customerName.toLowerCase().compareTo(
        second.customerName.toLowerCase(),
      );
    }
    return _compareDates(first.createdAt, second.createdAt, true);
  }

  int _compareDates(DateTime? first, DateTime? second, bool newestFirst) {
    if (first == null) return second == null ? 0 : 1;
    if (second == null) return -1;
    final comparison = first.compareTo(second);
    return newestFirst ? -comparison : comparison;
  }

  Future<void> _markPaid(OrderProvider provider, OrderModel order) async {
    if (_markingPaidOrders.contains(order.id)) return;
    setState(() => _markingPaidOrders.add(order.id));
    try {
      await provider.markPaid(order);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Order marked as paid.')));
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Unable to mark order as paid: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _markingPaidOrders.remove(order.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<OrderProvider>();
    final orders = OrderFilter.filter(
      orders: provider.orders,
      query: _searchController.text,
      status: _selectedStatus,
    )..sort(_compareOrders);

    return RefreshableStreamBody(
      onRefresh: provider.refresh,
      builder: (context, controller) {
        if (provider.loading || provider.error != null) {
          final message = provider.loading
              ? LoadingState(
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
                OrderCard(
                  order: order,
                  showCustomer: true,
                  action: _buildActions(provider, order),
                ),
          ],
        );
      },
    );
  }

  Widget _buildActions(OrderProvider provider, OrderModel order) {
    final next = OrderStatus.next(order.status);
    return Wrap(
      spacing: 8,
      children: [
        if (next != null)
          FilledButton(
            onPressed: () => provider.advance(order),
            child: Text('Mark $next'),
          ),
        if (OrderStatus.active.contains(order.status))
          TextButton(
            onPressed: () => provider.cancel(order),
            child: const Text('Cancel'),
          ),
        if (order.paymentStatus == PaymentStatus.pending &&
            (order.status == OrderStatus.ready ||
                order.status == OrderStatus.completed))
          FilledButton.tonal(
            onPressed: _markingPaidOrders.contains(order.id)
                ? null
                : () => _markPaid(provider, order),
            child: Text(
              _markingPaidOrders.contains(order.id)
                  ? 'Marking paid...'
                  : 'Mark paid',
            ),
          ),
      ],
    );
  }
}
