import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/order_model.dart';
import '../../providers/order_provider.dart';
import '../../widgets/atoms/empty_state.dart';
import '../../widgets/atoms/loading_state.dart';
import '../../widgets/organisms/order_card.dart';
import '../../widgets/organisms/refreshable_stream_body.dart';

class StaffOrdersScreen extends StatelessWidget {
  const StaffOrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<OrderProvider>();
    return RefreshableStreamBody(
      onRefresh: () async => p.refresh(),
      builder: (context, controller) {
        final Widget? message = p.loading
            ? LoadingState(onRefresh: p.refresh)
            : p.error != null
            ? EmptyState('Error: ${p.error}')
            : p.orders.isEmpty
            ? const EmptyState('No active orders')
            : null;

        if (message != null) {
          return ListView(
            controller: controller,
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              SizedBox(
                height: MediaQuery.sizeOf(context).height * 0.65,
                child: message,
              ),
            ],
          );
        }

        return ListView.builder(
          controller: controller,
          physics: const AlwaysScrollableScrollPhysics(),
          itemCount: p.orders.length,
          itemBuilder: (_, i) {
            final order = p.orders[i];
            final next = OrderStatus.next(order.status);
            return OrderCard(
              order: order,
              showCustomer: true,
              action: Wrap(
                spacing: 8,
                children: [
                  if (next != null)
                    FilledButton(
                      onPressed: () => p.advance(order),
                      child: Text('Mark $next'),
                    ),
                  if (OrderStatus.active.contains(order.status))
                    TextButton(
                      onPressed: () => p.cancel(order),
                      child: const Text('Cancel'),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
