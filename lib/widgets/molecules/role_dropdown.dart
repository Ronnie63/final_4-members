import 'package:flutter/material.dart';

class RoleDropdown extends StatelessWidget {
  const RoleDropdown({super.key, required this.value, required this.onChanged});

  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      decoration: const InputDecoration(labelText: 'Role'),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          items: const [
            DropdownMenuItem(value: 'student', child: Text('Student')),
            DropdownMenuItem(value: 'staff', child: Text('Staff member')),
          ],
          onChanged: (role) {
            if (role != null) onChanged(role);
          },
        ),
      ),
    );
  }
}
