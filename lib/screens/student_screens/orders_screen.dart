import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/order_provider.dart';
import '../../widgets/atoms/empty_state.dart';
import '../../widgets/atoms/loading_state.dart';
import '../../widgets/organisms/order_card.dart';
import '../../widgets/organisms/refreshable_stream_body.dart';

class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<OrderProvider>();
    return RefreshableStreamBody(
      onRefresh: () async => p.refresh(),
      builder: (context, controller) {
        final Widget? message = p.loading
            ? LoadingState(
                showIndicator: false,
                message: 'Loading orders...',
                onRefresh: p.refresh,
              )
            : p.error != null
            ? EmptyState('Error: ${p.error}')
            : p.orders.isEmpty
            ? const EmptyState('No orders yet')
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
          itemBuilder: (_, i) => OrderCard(order: p.orders[i]),
        );
      },
    );
  }
}
