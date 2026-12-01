import 'dart:convert';

import 'package:http/http.dart' as http;

class OrderWorkerService {
  OrderWorkerService({http.Client? client, String? workerUrl})
    : _client = client ?? http.Client(),
      _workerUrl =
          workerUrl ?? const String.fromEnvironment('IMAGE_UPLOAD_WORKER_URL');

  static final instance = OrderWorkerService();

  final http.Client _client;
  final String _workerUrl;

  Future<double> placeOrder({
    required String idToken,
    required List<Map<String, Object>> items,
    required double expectedTotal,
    required String pickupNote,
  }) async {
    if (idToken.trim().isEmpty) {
      throw ArgumentError.value(
        idToken,
        'idToken',
        'A Firebase token is required.',
      );
    }

    final response = await _client
        .post(
          _ordersUri(),
          headers: {
            'Authorization': 'Bearer ${idToken.trim()}',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            'items': items,
            'expectedTotal': expectedTotal,
            'pickupNote': pickupNote,
          }),
        )
        .timeout(const Duration(seconds: 30));

    final decoded = _decodeResponse(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final error = decoded is Map<String, dynamic> ? decoded['error'] : null;
      throw StateError(
        'Order placement failed (${response.statusCode}): '
        '${error is String ? error : response.body}',
      );
    }
    if (decoded is! Map<String, dynamic> ||
        decoded['total'] is! num ||
        !(decoded['total'] as num).isFinite ||
        (decoded['total'] as num) < 0 ||
        decoded['orderId'] is! String ||
        (decoded['orderId'] as String).isEmpty) {
      throw const FormatException(
        'The order Worker returned an invalid response.',
      );
    }
    return (decoded['total'] as num).toDouble();
  }

  Uri _ordersUri() {
    final configuredUrl = _workerUrl.trim();
    if (configuredUrl.isEmpty) {
      throw StateError(
        'Order placement is not configured. Set '
        'IMAGE_UPLOAD_WORKER_URL to the deployed Worker URL.',
      );
    }

    final baseUri = Uri.tryParse(configuredUrl);
    if (baseUri == null ||
        baseUri.host.isEmpty ||
        baseUri.scheme != 'https' ||
        baseUri.hasQuery ||
        baseUri.hasFragment ||
        baseUri.host == 'ik.imagekit.io' ||
        baseUri.host == 'upload.imagekit.io') {
      throw StateError(
        'IMAGE_UPLOAD_WORKER_URL must be a valid HTTPS Worker URL.',
      );
    }

    final basePath = baseUri.path.replaceFirst(RegExp(r'/+$'), '');
    return baseUri.replace(
      path: '$basePath/orders',
      query: null,
      fragment: null,
    );
  }

  dynamic _decodeResponse(String body) {
    if (body.trim().isEmpty) {
      return null;
    }
    try {
      return jsonDecode(body);
    } on FormatException {
      return body;
    }
  }
}
