import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../models/menu_item.dart';

class MenuItemFormDialog extends StatefulWidget {
  const MenuItemFormDialog({super.key, this.item, required this.onSave});

  final MenuItem? item;
  final Future<void> Function(MenuItemDraft draft) onSave;

  @override
  State<MenuItemFormDialog> createState() => _MenuItemFormDialogState();
}

class _MenuItemFormDialogState extends State<MenuItemFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _description;
  late final TextEditingController _price;
  late final TextEditingController _discountValue;
  late final TextEditingController _imageUrl;
  late String _category;
  late bool _available;
  late bool _discountEnabled;
  String _discountMode = 'amount';
  Uint8List? _imageData;
  String? _imageContentType;
  String? _selectedImageName;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    _name = TextEditingController(text: item?.name ?? '');
    _description = TextEditingController(text: item?.description ?? '');
    _price = TextEditingController(text: item?.price.toString() ?? '');
    _discountValue = TextEditingController(
      text: item != null && item.isDiscounted
          ? (item.discountValue ?? item.price - item.discountedPrice!)
                .toStringAsFixed(2)
          : '',
    );
    _imageUrl = TextEditingController(text: item?.imageUrl ?? '');
    _category = item?.category ?? 'Meals';
    _available = item?.available ?? true;
    _discountEnabled = item?.isDiscounted ?? false;
    _discountMode = item?.discountType ?? 'amount';
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _price.dispose();
    _discountValue.dispose();
    _imageUrl.dispose();
    super.dispose();
  }

  Future<void> _selectImage() async {
    try {
      final selected = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (selected == null || !mounted) return;
      final contentType = _imageMimeType(selected);
      final bytes = await selected.readAsBytes();
      if (!mounted) return;
      setState(() {
        _imageData = bytes;
        _imageContentType = contentType;
        _selectedImageName = selected.name;
        _imageUrl.clear();
        _error = null;
      });
    } catch (error) {
      if (mounted) setState(() => _error = 'Unable to select image: $error');
    }
  }

  double _discountedPrice(double price, double discount) {
    final value = _discountMode == 'percent'
        ? price * (1 - discount / 100)
        : price - discount;
    return (value * 100).roundToDouble() / 100;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final price = double.parse(_price.text.trim());
    double? discountedPrice;
    double? discountValue;
    if (_discountEnabled) {
      discountValue = double.parse(_discountValue.text.trim());
      if (!discountValue.isFinite) {
        setState(() => _error = 'Enter a finite discount value.');
        return;
      }
      if ((_discountMode == 'percent' && discountValue >= 100) ||
          (_discountMode == 'amount' && discountValue >= price)) {
        setState(() {
          _error = _discountMode == 'percent'
              ? 'The discount percentage must be less than 100%.'
              : 'The discount amount must be less than the regular price.';
        });
        return;
      }
      discountedPrice = _discountedPrice(price, discountValue);
      if (discountedPrice <= 0 || discountedPrice >= price) {
        setState(() {
          _error = 'The discount must reduce the price by at least ₱0.01.';
        });
        return;
      }
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSave(
        MenuItemDraft(
          id: widget.item?.id,
          name: _name.text.trim(),
          description: _description.text.trim(),
          category: _category,
          price: price,
          discountedPrice: discountedPrice,
          discountType: _discountEnabled ? _discountMode : null,
          discountValue: _discountEnabled ? discountValue : null,
          available: _available,
          imageUrl: _imageUrl.text.trim(),
          imageData: _imageData,
          imageContentType: _imageContentType,
        ),
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) setState(() => _error = 'Unable to save menu item: $error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final categories = <String>{
      'Meals',
      'Snacks',
      'Drinks',
      if (!const {'Meals', 'Snacks', 'Drinks'}.contains(_category)) _category,
    }.toList();

    return AlertDialog(
      title: Text(item == null ? 'Add menu item' : 'Edit ${item.name}'),
      content: SizedBox(
        width: 440,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _imagePreview(),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _saving ? null : _selectImage,
                  icon: const Icon(Icons.photo_library_outlined),
                  label: Text(
                    _selectedImageName == null
                        ? 'Choose image from gallery'
                        : 'Change selected image',
                  ),
                ),
                if (_selectedImageName != null)
                  TextButton.icon(
                    onPressed: _saving
                        ? null
                        : () => setState(() {
                            _imageData = null;
                            _imageContentType = null;
                            _selectedImageName = null;
                          }),
                    icon: const Icon(Icons.close),
                    label: Text('Remove $_selectedImageName'),
                  ),
                TextFormField(
                  key: const ValueKey('menu-item-image-url'),
                  controller: _imageUrl,
                  enabled: !_saving,
                  keyboardType: TextInputType.url,
                  decoration: const InputDecoration(
                    labelText: 'Or enter image URL',
                    hintText: 'https://...',
                  ),
                  onChanged: (value) {
                    setState(() {
                      if (value.isNotEmpty && _imageData != null) {
                        _imageData = null;
                        _imageContentType = null;
                        _selectedImageName = null;
                      }
                    });
                  },
                ),
                TextFormField(
                  key: const ValueKey('menu-item-name'),
                  controller: _name,
                  enabled: !_saving,
                  decoration: const InputDecoration(labelText: 'Name'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter an item name.'
                      : null,
                ),
                TextFormField(
                  controller: _description,
                  enabled: !_saving,
                  decoration: const InputDecoration(
                    labelText: 'Description (optional)',
                  ),
                  maxLines: 2,
                ),
                DropdownButtonFormField<String>(
                  key: const ValueKey('menu-item-category'),
                  initialValue: _category,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: [
                    for (final category in categories)
                      DropdownMenuItem(value: category, child: Text(category)),
                  ],
                  onChanged: _saving
                      ? null
                      : (value) {
                          if (value != null) setState(() => _category = value);
                        },
                ),
                TextFormField(
                  key: const ValueKey('menu-item-price'),
                  controller: _price,
                  enabled: !_saving,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Price',
                    prefixText: '₱',
                  ),
                  validator: (value) {
                    final price = double.tryParse(value?.trim() ?? '');
                    if (price == null || !price.isFinite || price <= 0) {
                      return 'Enter a price greater than 0.';
                    }
                    return null;
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _available,
                  onChanged: _saving
                      ? null
                      : (value) => setState(() => _available = value),
                  title: const Text('Available'),
                  subtitle: const Text('Turn off to mark this item sold out'),
                ),
                CheckboxListTile(
                  key: const ValueKey('menu-item-discount-toggle'),
                  contentPadding: EdgeInsets.zero,
                  value: _discountEnabled,
                  onChanged: _saving
                      ? null
                      : (value) =>
                            setState(() => _discountEnabled = value ?? false),
                  title: const Text('Apply discount'),
                  controlAffinity: ListTileControlAffinity.leading,
                ),
                if (_discountEnabled) ...[
                  DropdownButtonFormField<String>(
                    key: const ValueKey('menu-item-discount-mode'),
                    initialValue: _discountMode,
                    decoration: const InputDecoration(
                      labelText: 'Discount type',
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'amount',
                        child: Text('Fixed amount off'),
                      ),
                      DropdownMenuItem(
                        value: 'percent',
                        child: Text('Percentage'),
                      ),
                    ],
                    onChanged: _saving
                        ? null
                        : (value) {
                            if (value != null) {
                              setState(() => _discountMode = value);
                            }
                          },
                  ),
                  TextFormField(
                    key: const ValueKey('menu-item-discount-value'),
                    controller: _discountValue,
                    enabled: !_saving,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: _discountMode == 'percent'
                          ? 'Discount percentage'
                          : 'Amount off',
                      prefixText: _discountMode == 'amount' ? '₱' : null,
                      suffixText: _discountMode == 'percent' ? '%' : null,
                    ),
                    validator: (value) {
                      if (!_discountEnabled) return null;
                      final discount = double.tryParse(value?.trim() ?? '');
                      if (discount == null ||
                          !discount.isFinite ||
                          discount <= 0) {
                        return 'Enter a discount greater than 0.';
                      }
                      return null;
                    },
                  ),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(item == null ? 'Add item' : 'Save changes'),
        ),
      ],
    );
  }

  Widget _imagePreview() {
    if (_imageData != null) {
      return Image.memory(
        _imageData!,
        height: 140,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _emptyImage(),
      );
    }
    final url = _imageUrl.text.trim();
    if (url.isEmpty) return _emptyImage();
    return Image.network(
      url,
      height: 140,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => _emptyImage(),
    );
  }

  Widget _emptyImage() => Container(
    height: 100,
    alignment: Alignment.center,
    color: Theme.of(context).colorScheme.surfaceContainerHighest,
    child: const Icon(Icons.image_outlined, size: 36),
  );

  String _imageMimeType(XFile image) {
    final mimeType = image.mimeType?.trim().toLowerCase();
    if (mimeType != null && mimeType.startsWith('image/')) return mimeType;
    final extension = image.name.split('.').last.toLowerCase();
    final inferredMimeType = switch (extension) {
      'jpg' || 'jpeg' || 'jfif' => 'image/jpeg',
      'png' => 'image/png',
      'webp' => 'image/webp',
      'gif' => 'image/gif',
      'bmp' => 'image/bmp',
      'tif' || 'tiff' => 'image/tiff',
      'heic' => 'image/heic',
      'heif' => 'image/heif',
      'avif' => 'image/avif',
      'svg' => 'image/svg+xml',
      'ico' => 'image/vnd.microsoft.icon',
      _ => null,
    };
    if (inferredMimeType != null) return inferredMimeType;
    throw FormatException(
      'Could not determine the image type for "${image.name}".',
    );
  }
}
