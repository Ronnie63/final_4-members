import 'package:flutter/material.dart';

class SearchSortControls extends StatelessWidget {
  const SearchSortControls({
    required this.controller,
    required this.searchHint,
    required this.onSearchChanged,
    required this.sortValue,
    required this.sortOptions,
    required this.onSortChanged,
    this.showSort = true,
    super.key,
  });

  final TextEditingController controller;
  final String searchHint;
  final ValueChanged<String> onSearchChanged;
  final String sortValue;
  final Map<String, String> sortOptions;
  final ValueChanged<String> onSortChanged;
  final bool showSort;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onSearchChanged,
              decoration: InputDecoration(
                hintText: searchHint,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: controller.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        onPressed: () {
                          controller.clear();
                          onSearchChanged('');
                        },
                        icon: const Icon(Icons.clear),
                      ),
                border: const OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ),
          if (showSort) ...[
            const SizedBox(width: 8),
            PopupMenuButton<String>(
              tooltip: 'Sort',
              onSelected: onSortChanged,
              itemBuilder: (context) => [
                for (final option in sortOptions.entries)
                  PopupMenuItem(
                    value: option.key,
                    child: Row(
                      children: [
                        if (option.key == sortValue)
                          const Icon(Icons.check, size: 18)
                        else
                          const SizedBox(width: 18),
                        const SizedBox(width: 8),
                        Expanded(child: Text(option.value)),
                      ],
                    ),
                  ),
              ],
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.sort, size: 18),
                    const SizedBox(width: 3),
                    Text(
                      'Sort',
                      style: Theme.of(context).textTheme.labelLarge
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
