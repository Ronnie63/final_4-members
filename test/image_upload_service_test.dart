import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_4/services/image_upload_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('ImageUploadService', () {
    test(
      'sends image bytes and Firebase token to the menu Worker route',
      () async {
        final bytes = Uint8List.fromList([1, 2, 3]);
        final client = MockClient((request) async {
          expect(request.method, 'POST');
          expect(request.url.path, '/api/upload/menu');
          expect(request.headers['authorization'], 'Bearer firebase-token');
          expect(request.headers['content-type'], 'image/webp');
          expect(request.headers['x-file-name'], 'menu%20item.webp');
          expect(request.bodyBytes, bytes);
          return http.Response(
            jsonEncode({'url': 'https://ik.imagekit.io/canteen/menu.webp'}),
            200,
          );
        });
        final service = ImageUploadService(
          client: client,
          workerUrl: 'https://uploads.example.workers.dev/api/',
        );

        final url = await service.upload(
          purpose: ImageUploadPurpose.menu,
          bytes: bytes,
          contentType: 'image/webp',
          fileName: 'menu item.webp',
          idToken: 'firebase-token',
        );

        expect(url, 'https://ik.imagekit.io/canteen/menu.webp');
      },
    );

    test(
      'surfaces Worker errors instead of returning a fallback URL',
      () async {
        final service = ImageUploadService(
          client: MockClient(
            (_) async =>
                http.Response(jsonEncode({'error': 'Staff only.'}), 403),
          ),
          workerUrl: 'https://uploads.example.workers.dev',
        );

        await expectLater(
          service.upload(
            purpose: ImageUploadPurpose.profile,
            bytes: Uint8List.fromList([1]),
            contentType: 'image/png',
            fileName: 'profile.png',
            idToken: 'firebase-token',
          ),
          throwsA(
            isA<StateError>().having(
              (error) => error.toString(),
              'message',
              contains('Staff only.'),
            ),
          ),
        );
      },
    );

    test('uses the profile route and resolves the image MIME type', () async {
      final service = ImageUploadService(
        client: MockClient((request) async {
          expect(request.url.path, '/upload/profile');
          expect(request.headers['content-type'], 'image/jpeg');
          return http.Response(
            jsonEncode({'url': 'https://ik.imagekit.io/canteen/profile.jpg'}),
            200,
          );
        }),
        workerUrl: 'https://uploads.example.workers.dev',
      );

      final url = await service.upload(
        purpose: ImageUploadPurpose.profile,
        bytes: Uint8List.fromList([1]),
        contentType: ImageUploadService.resolveImageContentType(
          mimeType: null,
          fileName: 'profile.jpg',
        ),
        fileName: 'profile.jpg',
        idToken: 'firebase-token',
      );

      expect(url, 'https://ik.imagekit.io/canteen/profile.jpg');
    });

    test('rejects an ImageKit delivery endpoint as the Worker URL', () async {
      final service = ImageUploadService(
        client: MockClient((_) async => http.Response('', 200)),
        workerUrl: 'https://ik.imagekit.io/zpybtyinp/canteengo-user-profiles',
      );

      await expectLater(
        service.upload(
          purpose: ImageUploadPurpose.profile,
          bytes: Uint8List.fromList([1]),
          contentType: 'image/jpeg',
          fileName: 'profile.jpg',
          idToken: 'firebase-token',
        ),
        throwsA(
          isA<StateError>().having(
            (error) => error.toString(),
            'message',
            contains('not an upload Worker URL'),
          ),
        ),
      );
    });
  });
}
