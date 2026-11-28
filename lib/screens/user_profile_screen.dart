import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../core/navigation_refresh_observer.dart';
import '../providers/auth_provider.dart';
import '../services/image_upload_service.dart';
import '../widgets/molecules/editable_profile_field.dart';
import '../widgets/organisms/canteen_app_bar.dart';
import '../widgets/organisms/profile_overview.dart';

class UserProfileScreen extends StatefulWidget {
  const UserProfileScreen({
    super.key,
    this.onCartPressed,
    this.onOrdersPressed,
  });

  final VoidCallback? onCartPressed;
  final VoidCallback? onOrdersPressed;

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  final _phone = TextEditingController();
  final _address = TextEditingController();
  bool _fieldsInitialized = false;
  bool _editingPhone = false;
  bool _editingAddress = false;
  String? _savingField;
  bool _uploadingPhoto = false;
  String? _error;
  String? _uploadedPhotoUid;
  String? _uploadedPhotoUrl;
  String? _photoUrlBeforeUpload;

  @override
  void dispose() {
    _phone.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _saveProfileField(
    String uid,
    String field,
    TextEditingController controller,
  ) async {
    setState(() {
      _savingField = field;
      _error = null;
    });
    try {
      final reference = FirebaseFirestore.instance.collection('users').doc(uid);
      final latestProfile = await reference.get(
        const GetOptions(source: Source.server),
      );
      if (!latestProfile.exists) {
        throw StateError('The profile no longer exists.');
      }
      await reference.update({field: controller.text.trim()});
      if (mounted) {
        setState(() {
          if (field == 'phone') {
            _editingPhone = false;
          } else {
            _editingAddress = false;
          }
        });
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Profile updated')));
      }
    } catch (error) {
      if (mounted) {
        setState(() => _error = 'Unable to save profile: $error');
      }
    } finally {
      if (mounted) setState(() => _savingField = null);
    }
  }

  Future<void> _signOut() async {
    final auth = context.read<AuthProvider>();
    await auth.logout();
    if (!mounted) return;
    if (auth.error != null) {
      setState(() => _error = 'Unable to sign out: ${auth.error}');
      return;
    }
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  Future<void> _selectProfilePhoto(String uid, String currentPhotoUrl) async {
    setState(() {
      _uploadingPhoto = true;
      _error = null;
    });
    try {
      final selected = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 512,
        maxHeight: 512,
      );
      if (selected == null || !mounted) return;

      final user = FirebaseAuth.instance.currentUser;
      if (user == null || user.uid != uid) {
        throw StateError('The signed-in user changed before the upload.');
      }
      final idToken = await user.getIdToken();
      if (idToken == null || idToken.isEmpty) {
        throw StateError('Could not get a Firebase sign-in token.');
      }
      final photoUrl = await ImageUploadService.instance.upload(
        purpose: ImageUploadPurpose.profile,
        bytes: await selected.readAsBytes(),
        contentType: ImageUploadService.resolveImageContentType(
          mimeType: selected.mimeType,
          fileName: selected.name,
        ),
        fileName: selected.name,
        idToken: idToken,
      );
      await FirebaseFirestore.instance.collection('users').doc(uid).update({
        'photo_url': photoUrl,
      });
      if (mounted) {
        setState(() {
          _uploadedPhotoUid = uid;
          _uploadedPhotoUrl = photoUrl;
          _photoUrlBeforeUpload = currentPhotoUrl;
        });
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Profile photo updated')));
      }
    } catch (error) {
      if (mounted) setState(() => _error = 'Unable to upload photo: $error');
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  void _openStudentTab(VoidCallback? onPressed) {
    if (onPressed == null) return;
    Navigator.of(context).pop();
    onPressed();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    if (user == null) {
      return Scaffold(
        appBar: const CanteenAppBar(title: 'User profile'),
        body: const Center(child: Text('No signed-in user')),
      );
    }

    return Scaffold(
      appBar: const CanteenAppBar(title: 'User profile'),
      body: NavigationLoadingBody(
        child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text('Unable to load profile: ${snapshot.error}'),
                ),
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final data = snapshot.data!.data() ?? <String, dynamic>{};
            if (!_fieldsInitialized || !_editingPhone) {
              _phone.text = (data['phone'] as String?) ?? '';
            }
            if (!_fieldsInitialized || !_editingAddress) {
              _address.text = (data['address'] as String?) ?? '';
            }
            _fieldsInitialized = true;
            final name =
                (data['fullname'] as String?) ??
                (data['name'] as String?) ??
                user.displayName ??
                user.email?.split('@').first ??
                'User';
            final email = (data['email'] as String?) ?? user.email ?? '';
            final storedPhotoUrl =
                (data['photo_url'] as String?) ??
                (data['photoUrl'] as String?) ??
                '';
            final hasLocalPhoto =
                _uploadedPhotoUid == user.uid && _uploadedPhotoUrl != null;
            final storedPhotoChanged =
                storedPhotoUrl != _photoUrlBeforeUpload &&
                storedPhotoUrl != _uploadedPhotoUrl;
            final photoUrl = hasLocalPhoto && !storedPhotoChanged
                ? _uploadedPhotoUrl!
                : storedPhotoUrl;
            final role =
                (data['role'] as String?)?.toLowerCase() ??
                (context.read<AuthProvider>().status == AuthStatus.staff
                    ? 'staff'
                    : 'student');

            return ListView(
              padding: const EdgeInsets.all(24),
              children: [
                ProfileOverview(
                  name: name,
                  email: email,
                  photoUrl: photoUrl,
                  role: role,
                  uploadingPhoto: _uploadingPhoto,
                  onChangePhoto: () => _selectProfilePhoto(user.uid, photoUrl),
                  onCartPressed:
                      role == 'student' && widget.onCartPressed != null
                      ? () => _openStudentTab(widget.onCartPressed)
                      : null,
                  onOrdersPressed:
                      role == 'student' && widget.onOrdersPressed != null
                      ? () => _openStudentTab(widget.onOrdersPressed)
                      : null,
                ),
                const SizedBox(height: 32),
                EditableProfileField(
                  controller: _phone,
                  label: 'Contact phone',
                  icon: Icons.phone_outlined,
                  isEditing: _editingPhone,
                  isSaving: _savingField == 'phone',
                  onEdit: () {
                    setState(() {
                      _phone.text = (data['phone'] as String?) ?? '';
                      _editingPhone = true;
                      _error = null;
                    });
                  },
                  onCancel: () => setState(() {
                    _phone.text = (data['phone'] as String?) ?? '';
                    _editingPhone = false;
                  }),
                  onSave: () => _saveProfileField(user.uid, 'phone', _phone),
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 16),
                EditableProfileField(
                  controller: _address,
                  label: 'Address',
                  icon: Icons.home_outlined,
                  isEditing: _editingAddress,
                  isSaving: _savingField == 'address',
                  onEdit: () {
                    setState(() {
                      _address.text = (data['address'] as String?) ?? '';
                      _editingAddress = true;
                      _error = null;
                    });
                  },
                  onCancel: () => setState(() {
                    _address.text = (data['address'] as String?) ?? '';
                    _editingAddress = false;
                  }),
                  onSave: () =>
                      _saveProfileField(user.uid, 'address', _address),
                  keyboardType: TextInputType.streetAddress,
                  maxLines: 2,
                ),
                if (_error != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _savingField != null || _uploadingPhoto
                      ? null
                      : _signOut,
                  child: const Text('Sign out'),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
