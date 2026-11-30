import 'package:flutter/material.dart';

import '../molecules/profile_avatar.dart';

class ProfileOverview extends StatelessWidget {
  const ProfileOverview({
    super.key,
    required this.name,
    required this.email,
    required this.photoUrl,
    required this.role,
    required this.uploadingPhoto,
    required this.onChangePhoto,
    this.onCartPressed,
    this.onOrdersPressed,
  });

  final String name;
  final String email;
  final String photoUrl;
  final String role;
  final bool uploadingPhoto;
  final VoidCallback onChangePhoto;
  final VoidCallback? onCartPressed;
  final VoidCallback? onOrdersPressed;

  bool get isStudent => role == 'student';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final badgeColor = isStudent ? Colors.lime : const Color(0xFFFF6347);
    final displayRole = isStudent ? 'Student' : 'Staff';

    return LayoutBuilder(
      builder: (context, constraints) {
        final radius = constraints.maxWidth < 440 ? 44.0 : 56.0;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Stack(
                        alignment: Alignment.bottomRight,
                        children: [
                          ProfilePhoto(
                            url: photoUrl,
                            name: name,
                            radius: radius,
                          ),
                          IconButton.filled(
                            tooltip: 'Change profile photo',
                            onPressed: uploadingPhoto ? null : onChangePhoto,
                            icon: uploadingPhoto
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.camera_alt),
                          ),
                        ],
                      ),
                      SizedBox(width: constraints.maxWidth < 440 ? 16 : 28),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: badgeColor,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          child: Text(
                            displayRole,
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: isStudent
                                  ? FontWeight.normal
                                  : FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Text(
                    name,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(email),
                ],
              ),
            ),
            if (isStudent &&
                (onCartPressed != null || onOrdersPressed != null)) ...[
              const SizedBox(width: 12),
              IntrinsicWidth(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FilledButton.tonalIcon(
                      onPressed: onCartPressed,
                      icon: const Icon(Icons.shopping_cart_outlined),
                      label: const Text('Cart'),
                    ),
                    const SizedBox(height: 8),
                    FilledButton.tonalIcon(
                      onPressed: onOrdersPressed,
                      icon: const Icon(Icons.receipt_long_outlined),
                      label: const Text('Orders'),
                    ),
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
