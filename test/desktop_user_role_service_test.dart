import 'dart:convert';

import 'package:firestore_client/firestore_client.dart' as fc;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:spectrumpit/src/models/user_role.dart';
import 'package:spectrumpit/src/services/desktop_user_role_service.dart';

fc.Firestore _firestore(MockClient client, {String? token = 'tok'}) =>
    fc.Firestore(
      projectId: 'demo',
      idTokenProvider: () async => token,
      httpClient: client,
    );

String _profileDoc(String uid, List<String> roles) => jsonEncode({
  'name': 'projects/demo/databases/(default)/documents/userProfiles/$uid',
  'fields': fc.FirestoreValueCodec.encodeFields(<String, dynamic>{
    'uid': uid,
    'displayName': 'User $uid',
    'roles': roles,
  }),
});

void main() {
  group('fetchOrCreateProfile', () {
    test('reads an existing profile', () async {
      final service = DesktopUserRoleService(
        firestore: _firestore(
          MockClient(
            (_) async => http.Response(_profileDoc('u1', ['pit']), 200),
          ),
        ),
      );
      expect((await service.fetchOrCreateProfile(uid: 'u1')).roles, {
        UserRole.pit,
      });
    });

    test('creates a pit profile on first sign-in (404)', () async {
      var createCalled = false;
      final service = DesktopUserRoleService(
        firestore: _firestore(
          MockClient((request) async {
            if (request.method == 'GET') {
              return http.Response('not found', 404);
            }
            createCalled = true;
            expect(request.url.queryParameters['documentId'], 'u1');
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            final fields = (body['fields'] as Map).cast<String, dynamic>();
            expect(
              fc.FirestoreValueCodec.decode(
                (fields['roles'] as Map).cast<String, dynamic>(),
              ),
              ['pit'],
            );
            return http.Response(_profileDoc('u1', ['pit']), 200);
          }),
        ),
      );
      final profile = await service.fetchOrCreateProfile(
        uid: 'u1',
        displayName: 'D',
      );
      expect(profile.roles, {UserRole.pit});
      expect(createCalled, isTrue);
    });

    test('throws when the read fails (denied/offline)', () async {
      final service = DesktopUserRoleService(
        firestore: _firestore(
          MockClient((_) async => http.Response('denied', 403)),
        ),
      );
      await expectLater(
        service.fetchOrCreateProfile(uid: 'u1'),
        throwsA(anything),
      );
    });

    test('a create race (already-exists) re-fetches the profile another device made', () async {
      var getCalls = 0;
      final service = DesktopUserRoleService(
        firestore: _firestore(
          MockClient((request) async {
            if (request.method == 'GET') {
              getCalls++;
              if (getCalls == 1) return http.Response('not found', 404);
              return http.Response(_profileDoc('u1', ['admin']), 200);
            }
            return http.Response(
              jsonEncode({
                'error': {
                  'code': 409,
                  'message': 'Document already exists',
                  'status': 'ALREADY_EXISTS',
                },
              }),
              409,
            );
          }),
        ),
      );
      expect((await service.fetchOrCreateProfile(uid: 'u1')).roles, {
        UserRole.admin,
      });
    });

    test(
      'a create failure that is not a race throws instead of returning pit',
      () async {
        final service = DesktopUserRoleService(
          firestore: _firestore(
            MockClient((request) async {
              if (request.method == 'GET') {
                return http.Response('not found', 404);
              }
              return http.Response('denied', 403);
            }),
          ),
        );
        await expectLater(
          service.fetchOrCreateProfile(uid: 'u1'),
          throwsA(anything),
        );
      },
    );
  });

  test('updateRoles patches only the roles field', () async {
    late Uri captured;
    final service = DesktopUserRoleService(
      firestore: _firestore(
        MockClient((request) async {
          captured = request.url;
          expect(request.method, 'PATCH');
          return http.Response(_profileDoc('u2', ['pit']), 200);
        }),
      ),
    );
    await service.updateRoles('u2', {UserRole.pit});
    expect(captured.path, endsWith('userProfiles/u2'));
    expect(captured.query, contains('updateMask.fieldPaths=roles'));
  });

  test('streamAllProfiles polls and emits the sorted roster', () async {
    final service = DesktopUserRoleService(
      pollInterval: const Duration(milliseconds: 5),
      firestore: _firestore(
        MockClient(
          (_) async => http.Response(
            jsonEncode({
              'documents': [
                jsonDecode(_profileDoc('u2', ['pit'])),
                jsonDecode(_profileDoc('u1', ['admin'])),
              ],
            }),
            200,
          ),
        ),
      ),
    );
    final roster = await service.streamAllProfiles().first;
    expect(roster.map((p) => p.uid), ['u1', 'u2']);
    expect(roster.first.roles, {UserRole.admin});
  });

  test('streamAllProfiles errors when the first poll fails', () async {
    final service = DesktopUserRoleService(
      pollInterval: const Duration(milliseconds: 5),
      firestore: _firestore(
        MockClient((_) async => http.Response('denied', 403)),
      ),
    );
    await expectLater(service.streamAllProfiles().first, throwsA(anything));
  });

  test(
    'a failed poll after a successful emit keeps the stream alive',
    () async {
      var calls = 0;
      final service = DesktopUserRoleService(
        pollInterval: const Duration(milliseconds: 5),
        firestore: _firestore(
          MockClient((_) async {
            calls++;
            if (calls == 2) {
              return http.Response('temporarily unavailable', 503);
            }
            final docs = calls == 1
                ? [
                    jsonDecode(_profileDoc('u1', ['admin'])),
                  ]
                : [
                    jsonDecode(_profileDoc('u1', ['admin'])),
                    jsonDecode(_profileDoc('u2', ['pit'])),
                  ];
            return http.Response(jsonEncode({'documents': docs}), 200);
          }),
        ),
      );

      final rosters = await service.streamAllProfiles().take(2).toList();
      expect(rosters.first.map((p) => p.uid), ['u1']);
      expect(rosters.last.map((p) => p.uid), ['u1', 'u2']);
      expect(calls, greaterThanOrEqualTo(3));
    },
  );
}
