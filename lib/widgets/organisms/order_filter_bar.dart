import 'package:flutter/material.dart';

import '../../models/order_model.dart';
import '../molecules/search_sort_controls.dart';

class OrderFilterBar extends StatelessWidget {
  const OrderFilterBar({
    required this.searchController,
    required this.onSearchChanged,
    required this.selectedStatus,
    required this.onStatusChanged,
    required this.sortValue,
    required this.sortOptions,
    required this.onSortChanged,
    super.key,
  });

  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final String selectedStatus;
  final ValueChanged<String> onStatusChanged;
  final String sortValue;
  final Map<String, String> sortOptions;
  final ValueChanged<String> onSortChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SearchSortControls(
          controller: searchController,
          searchHint: 'Search orders...',
          onSearchChanged: onSearchChanged,
          sortValue: sortValue,
          sortOptions: sortOptions,
          onSortChanged: onSortChanged,
        ),
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            children: [
              for (final status in OrderStatus.filters)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(_label(status)),
                    selected: selectedStatus == status,
                    onSelected: (_) => onStatusChanged(status),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  String _label(String status) {
    if (status == 'all') return 'All';
    return '${status[0].toUpperCase()}${status.substring(1)}';
  }
}
