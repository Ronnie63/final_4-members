import 'package:flutter/material.dart';

class EditableProfileField extends StatelessWidget {
  const EditableProfileField({
    super.key,
    required this.controller,
    required this.label,
    required this.icon,
    required this.isEditing,
    required this.isSaving,
    required this.onEdit,
    required this.onCancel,
    required this.onSave,
    required this.keyboardType,
    this.maxLines = 1,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;
  final bool isEditing;
  final bool isSaving;
  final VoidCallback onEdit;
  final VoidCallback onCancel;
  final VoidCallback onSave;
  final TextInputType keyboardType;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      readOnly: !isEditing,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        suffixIcon: isEditing
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Save $label',
                    onPressed: isSaving ? null : onSave,
                    icon: isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.check),
                  ),
                  IconButton(
                    tooltip: 'Cancel editing $label',
                    onPressed: isSaving ? null : onCancel,
                    icon: const Icon(Icons.close),
                  ),
                ],
              )
            : IconButton(
                tooltip: 'Edit $label',
                onPressed: isSaving ? null : onEdit,
                icon: const Icon(Icons.edit),
              ),
      ),
      keyboardType: keyboardType,
      maxLines: maxLines,
    );
  }
}
