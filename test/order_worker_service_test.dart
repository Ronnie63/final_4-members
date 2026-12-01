import 'dart:convert';

import 'package:flutter_application_4/services/order_worker_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('sends an authenticated order request to the Worker', () async {
    final service = OrderWorkerService(
      client: MockClient((request) async {
        expect(request.url.path, '/orders');
        expect(request.headers['authorization'], 'Bearer firebase-token');
        expect(request.headers['content-type'], 'application/json');
        expect(jsonDecode(request.body), {
          'items': [
            {'itemId': 'meal-1', 'quantity': 2},
          ],
          'expectedTotal': 20,
          'pickupNote': 'Lunch',
        });
        return http.Response(
          jsonEncode({'orderId': 'order-1', 'total': 20}),
          201,
        );
      }),
      workerUrl: 'https://canteengo-image-upload.example.workers.dev',
    );

    final total = await service.placeOrder(
      idToken: 'firebase-token',
      items: const [
        {'itemId': 'meal-1', 'quantity': 2},
      ],
      expectedTotal: 20,
      pickupNote: 'Lunch',
    );

    expect(total, 20);
  });

  test('surfaces Worker errors without accepting unsuccessful responses', () {
    final service = OrderWorkerService(
      client: MockClient(
        (_) async =>
            http.Response(jsonEncode({'error': 'Menu prices changed.'}), 409),
      ),
      workerUrl: 'https://canteengo-image-upload.example.workers.dev',
    );

    expect(
      service.placeOrder(
        idToken: 'firebase-token',
        items: const [
          {'itemId': 'meal-1', 'quantity': 1},
        ],
        expectedTotal: 10,
        pickupNote: '',
      ),
      throwsA(
        isA<StateError>().having(
          (error) => error.message,
          'message',
          contains('Menu prices changed.'),
        ),
      ),
    );
  });

  test('requires a valid Worker URL and Firebase token', () {
    final missingWorker = OrderWorkerService(
      client: MockClient((_) async => http.Response('', 200)),
      workerUrl: '',
    );
    expect(
      missingWorker.placeOrder(
        idToken: 'firebase-token',
        items: const [],
        expectedTotal: 0,
        pickupNote: '',
      ),
      throwsStateError,
    );

    final configuredWorker = OrderWorkerService(
      client: MockClient((_) async => http.Response('', 200)),
      workerUrl: 'https://canteengo-image-upload.example.workers.dev',
    );
    expect(
      configuredWorker.placeOrder(
        idToken: ' ',
        items: const [],
        expectedTotal: 0,
        pickupNote: '',
      ),
      throwsArgumentError,
    );
  });
}
