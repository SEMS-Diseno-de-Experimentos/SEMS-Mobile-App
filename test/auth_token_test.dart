import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/features/auth/data/repositories/auth_repository_impl.dart';

void main() {
  group('AuthRepositoryImpl JWT base64url decoding', () {
    test('decodes payload with base64url characters (- and _)', () {
      final payloadMap = {
        'userId': 'user-123',
        'email': 'test+sems@example.com',
        'fullName': 'Usuario Perú',
        'roles': ['ADMIN'],
      };
      final header = base64Url.encode(utf8.encode('{"alg":"HS256","typ":"JWT"}')).replaceAll('=', '');
      final payload = base64Url.encode(utf8.encode(jsonEncode(payloadMap))).replaceAll('=', '');
      final token = '$header.$payload.signature';

      final decoded = AuthRepositoryImpl.decodeJwtPayload(token);
      expect(decoded, isNotNull);
      expect(decoded!['userId'], 'user-123');
      expect(decoded['email'], 'test+sems@example.com');
      expect(decoded['fullName'], 'Usuario Perú');
    });

    test('returns null for malformed token', () {
      expect(AuthRepositoryImpl.decodeJwtPayload('invalid.token'), isNull);
    });

    test('extractUserId resolves claim priority', () {
      expect(AuthRepositoryImpl.extractUserId({'userId': 'u1', 'sub': 'u2'}), 'u1');
      expect(AuthRepositoryImpl.extractUserId({'sub': 'u2'}), 'u2');
      expect(AuthRepositoryImpl.extractUserId({}), '');
    });
  });
}
