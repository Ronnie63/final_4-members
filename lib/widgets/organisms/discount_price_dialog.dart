import 'package:flutter/material.dart';

import '../../models/menu_item.dart';

class DiscountPriceDialog extends StatefulWidget {
  const DiscountPriceDialog({
    super.key,
    required this.item,
    required this.onSave,
  });

  final MenuItem item;
  final Future<void> Function(double? price) onSave;

  @override
  State<DiscountPriceDialog> createState() => _DiscountPriceDialogState();
}

class _DiscountPriceDialogState extends State<DiscountPriceDialog> {
  late final TextEditingController _price;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _price = TextEditingController(
      text: widget.item.isDiscounted
          ? widget.item.discountedPrice!.toString()
          : '',
    );
  }

  @override
  void dispose() {
    _price.dispose();
    super.dispose();
  }

  Future<void> _save(double? price) async {
    if (price != null && (price <= 0 || price >= widget.item.price)) {
      setState(() {
        _error =
            'Enter a price greater than 0 and less than the regular price.';
      });
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSave(price);
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) setState(() => _error = 'Unable to save discount: $error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Discount for ${widget.item.name}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Regular price: ₱${widget.item.price.toStringAsFixed(2)}'),
          const SizedBox(height: 12),
          TextField(
            controller: _price,
            enabled: !_saving,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Discounted price',
              prefixText: '₱',
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        if (widget.item.isDiscounted)
          TextButton(
            onPressed: _saving ? null : () => _save(null),
            child: const Text('Remove discount'),
          ),
        FilledButton(
          onPressed: _saving
              ? null
              : () {
                  final price = double.tryParse(_price.text.trim());
                  if (price == null) {
                    setState(() => _error = 'Enter a valid discounted price.');
                    return;
                  }
                  _save(price);
                },
          child: _saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Save'),
        ),
      ],
    );
  }
}
