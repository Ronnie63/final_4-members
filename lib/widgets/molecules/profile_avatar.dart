import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class UserProfileAvatar extends StatefulWidget {
  const UserProfileAvatar({required this.uid, required this.name, super.key});

  final String uid;
  final String? name;

  @override
  State<UserProfileAvatar> createState() => _UserProfileAvatarState();
}

class _UserProfileAvatarState extends State<UserProfileAvatar> {
  Stream<DocumentSnapshot<Map<String, dynamic>>>? _profileStream;

  @override
  void initState() {
    super.initState();
    _updateProfileStream();
  }

  @override
  void didUpdateWidget(covariant UserProfileAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.uid != oldWidget.uid) _updateProfileStream();
  }

  void _updateProfileStream() {
    _profileStream = widget.uid.isEmpty
        ? null
        : FirebaseFirestore.instance
              .collection('users')
              .doc(widget.uid)
              .snapshots();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.uid.isEmpty) {
      return ProfilePhoto(url: '', name: widget.name ?? '', radius: 18);
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _profileStream,
      builder: (context, snapshot) {
        final data = snapshot.data?.data();
        return ProfilePhoto(
          url:
              (data?['photo_url'] as String?) ??
              (data?['photoUrl'] as String?) ??
              '',
          name:
              (data?['fullname'] as String?) ??
              (data?['name'] as String?) ??
              widget.name ??
              '',
          radius: 18,
        );
      },
    );
  }
}

class ProfilePhoto extends StatelessWidget {
  const ProfilePhoto({
    super.key,
    required this.url,
    required this.name,
    required this.radius,
  });

  final String url;
  final String name;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final diameter = radius * 2;
    final fallback = CircleAvatar(
      radius: radius,
      backgroundColor: Theme.of(context).colorScheme.primaryContainer,
      child: Text(
        _initials(name),
        style: TextStyle(fontWeight: FontWeight.bold, fontSize: radius * 0.65),
      ),
    );
    if (url.isEmpty) return fallback;

    return ClipOval(
      child: Image.network(
        key: ValueKey(url),
        url,
        width: diameter,
        height: diameter,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => fallback,
      ),
    );
  }
}

String _initials(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty);
  final words = parts.toList();
  if (words.isEmpty) return 'U';
  if (words.length == 1) {
    final word = words.first;
    return word.substring(0, word.length > 1 ? 2 : 1).toUpperCase();
  }
  return '${words.first[0]}${words.last[0]}'.toUpperCase();
}
