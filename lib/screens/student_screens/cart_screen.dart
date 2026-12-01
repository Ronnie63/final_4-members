import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/cart_provider.dart';
import '../../providers/menu_provider.dart';
import '../../providers/order_provider.dart';
import '../../widgets/atoms/empty_state.dart';
import '../../widgets/molecules/cart_tile.dart';
import '../../widgets/organisms/cart_summary.dart';
import '../../widgets/organisms/refreshable_stream_body.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});
  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final _note = TextEditingController();
  bool _placing = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _place() async {
    final cart = context.read<CartProvider>();
    final orders = context.read<OrderProvider>();
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _placing = true);
    try {
      final chargedTotal = await orders.placeOrder(
        lines: cart.lines,
        total: cart.total,
        note: _note.text.trim(),
      );
      if (!mounted) return;
      cart.clear();
      _note.clear();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Order placed! Cash due at pickup: ₱${chargedTotal.toStringAsFixed(2)}. Check My Orders.',
          ),
        ),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Failed to place order: $e')),
      );
    } finally {
      if (mounted) setState(() => _placing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();

    return Column(
      children: [
        Expanded(
          child: RefreshableStreamBody(
            onRefresh: () async {
              final menu = context.read<MenuProvider>();
              await menu.refresh();
              if (context.mounted) cart.syncMenu(menu.items);
            },
            builder: (context, controller) => ListView(
              controller: controller,
              physics: const AlwaysScrollableScrollPhysics(),
              children: cart.isEmpty
                  ? [
                      SizedBox(
                        height: MediaQuery.sizeOf(context).height * 0.65,
                        child: const EmptyState('Your cart is empty'),
                      ),
                    ]
                  : [
                      for (final line in cart.lines)
                        CartTile(
                          line: line,
                          onAdd: () => cart.add(line.item),
                          onRemove: () => cart.remove(line.item),
                        ),
                    ],
            ),
          ),
        ),
        if (!cart.isEmpty)
          CartSummary(
            noteController: _note,
            total: cart.total,
            placing: _placing,
            onPlace: _place,
          ),
      ],
    );
  }
}
