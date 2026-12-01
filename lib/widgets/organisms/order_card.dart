import 'package:flutter/material.dart';

import '../../models/order_model.dart';
import '../atoms/peso_text.dart';
import '../atoms/status_chip.dart';

class OrderCard extends StatelessWidget {
  const OrderCard({
    super.key,
    required this.order,
    this.showCustomer = false,
    this.action,
  });

  final OrderModel order;
  final bool showCustomer;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    showCustomer
                        ? order.customerName
                        : 'Order #${order.shortId}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                StatusChip(order.status),
              ],
            ),
            if (showCustomer) ...[
              const SizedBox(height: 4),
              Text(
                'Order ID: ${order.shortId}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              if (order.customerEmail.isNotEmpty)
                Text('Email: ${order.customerEmail}'),
              if (order.customerPhone.isNotEmpty)
                Text('Phone: ${order.customerPhone}'),
              if (order.customerAddress.isNotEmpty)
                Text('Address: ${order.customerAddress}'),
            ],
            if (order.createdAt != null) ...[
              const SizedBox(height: 4),
              Text(
                'Ordered on ${MaterialLocalizations.of(context).formatMediumDate(order.createdAt!.toLocal())}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 8),
            for (final i in order.items) Text('${i.qty}x ${i.name}'),
            if (order.pickupNote.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                'Pickup: ${order.pickupNote}',
                style: const TextStyle(fontStyle: FontStyle.italic),
              ),
            ],
            const SizedBox(height: 6),
            Text(
              'Cash on pickup: ${order.paymentStatus == PaymentStatus.paid ? 'Paid' : 'Unpaid'}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            PesoText(
              order.total,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            if (action != null) ...[
              const SizedBox(height: 8),
              Align(alignment: Alignment.centerRight, child: action),
            ],
          ],
        ),
      ),
    );
  }
}
