import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

enum ImageUploadPurpose { menu, profile }

class ImageUploadService {
  ImageUploadService({http.Client? client, String? workerUrl})
    : _client = client ?? http.Client(),
      _workerUrl =
          workerUrl ?? const String.fromEnvironment('IMAGE_UPLOAD_WORKER_URL');

  static final instance = ImageUploadService();

  final http.Client _client;
  final String _workerUrl;

  Future<String> upload({
    required ImageUploadPurpose purpose,
    required Uint8List bytes,
    required String contentType,
    required String fileName,
    required String idToken,
  }) async {
    if (bytes.isEmpty) {
      throw ArgumentError.value(bytes, 'bytes', 'Image data cannot be empty.');
    }
    if (!_isImageContentType(contentType)) {
      throw ArgumentError.value(
        contentType,
        'contentType',
        'A valid image MIME type is required.',
      );
    }
    if (idToken.trim().isEmpty) {
      throw ArgumentError.value(
        idToken,
        'idToken',
        'A Firebase token is required.',
      );
    }

    final uri = _uploadUri(purpose);
    final response = await _client
        .post(
          uri,
          headers: {
            'Authorization': 'Bearer ${idToken.trim()}',
            'Content-Type': contentType,
            'X-File-Name': Uri.encodeComponent(fileName),
          },
          body: bytes,
        )
        .timeout(const Duration(minutes: 2));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError(
        'Image upload failed (${response.statusCode}): '
        '${_errorMessage(response.body)}',
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException(
        'The image upload Worker returned an invalid response.',
      );
    }
    final imageUrl = decoded['url'];
    final parsedUrl = imageUrl is String ? Uri.tryParse(imageUrl) : null;
    if (parsedUrl == null ||
        !parsedUrl.hasAuthority ||
        parsedUrl.scheme != 'https') {
      throw const FormatException(
        'The image upload Worker response must contain a valid URL field.',
      );
    }
    return parsedUrl.toString();
  }

  Uri _uploadUri(ImageUploadPurpose purpose) {
    final configuredUrl = _workerUrl.trim();
    if (configuredUrl.isEmpty) {
      throw StateError(
        'Image uploads are not configured. Set '
        'IMAGE_UPLOAD_WORKER_URL to the deployed Worker URL.',
      );
    }

    final baseUri = Uri.tryParse(configuredUrl);
    if (baseUri?.host == 'ik.imagekit.io' ||
        baseUri?.host == 'upload.imagekit.io') {
      throw StateError(
        'IMAGE_UPLOAD_WORKER_URL is an ImageKit endpoint, not an upload '
        'Worker URL. Set it to the deployed Worker URL.',
      );
    }
    if (baseUri == null ||
        baseUri.host.isEmpty ||
        baseUri.scheme != 'https' ||
        baseUri.hasQuery ||
        baseUri.hasFragment) {
      throw StateError(
        'IMAGE_UPLOAD_WORKER_URL must be a valid HTTPS Worker URL.',
      );
    }

    final basePath = baseUri.path.replaceFirst(RegExp(r'/+$'), '');
    return baseUri.replace(
      path: '$basePath/upload/${purpose.name}',
      query: null,
      fragment: null,
    );
  }

  static String resolveImageContentType({
    required String? mimeType,
    required String fileName,
  }) {
    final normalizedMimeType = mimeType?.trim().toLowerCase();
    if (normalizedMimeType != null && _isImageContentType(normalizedMimeType)) {
      return normalizedMimeType;
    }

    final extension = fileName.split('.').last.toLowerCase();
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
      'Could not determine the image type for "$fileName".',
    );
  }

  static bool _isImageContentType(String value) =>
      RegExp(r'^image/[a-z0-9][a-z0-9.+-]*$').hasMatch(value.toLowerCase());

  String _errorMessage(String body) {
    if (body.trim().isEmpty) return 'The Worker returned an empty response.';
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        final message = decoded['error'] ?? decoded['message'];
        if (message is String && message.trim().isNotEmpty) return message;
      }
    } on FormatException {
      return body;
    }
    return body;
  }
}
