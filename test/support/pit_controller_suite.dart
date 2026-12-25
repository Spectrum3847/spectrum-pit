import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:spectrumpit/src/models/pit_model.dart';
import 'package:spectrumpit/src/services/spectrum_auth_service.dart';
import 'package:spectrumpit/src/state/pit_controller_mixin.dart';

import 'fake_pit_sync.dart';
import 'fake_spectrum_auth_service.dart';

const _signedInUser = SpectrumUser(uid: 'uid-1', displayName: 'Tester');

void pitControllerSuite<T extends PitModel, S extends FakePitSync<T>>({
  required String cacheKey,
  required S Function() newSync,
  required PitControllerMixin<T> Function(SpectrumAuthService, S) newController,
  required T Function(String id) item,
}) {
  group('shared controller behaviour', () {
    late S sync;
    late FakeSpectrumAuthService auth;

    setUp(() {
      sync = newSync();
      SharedPreferences.setMockInitialValues({});
    });

    PitControllerMixin<T> build({bool signedIn = false}) {
      auth = FakeSpectrumAuthService(
        initialUser: signedIn ? _signedInUser : null,
      );
      return newController(auth, sync);
    }

    Iterable<String> ids(PitControllerMixin<T> controller) =>
        controller.items.map((i) => i.id);

    test('cold start loads the cache when signed out', () async {
      final cached = item('a');
      SharedPreferences.setMockInitialValues({
        cacheKey: jsonEncode([
          {...cached.toJson(), 'id': cached.id},
        ]),
      });
      final controller = build();

      await controller.bootstrap();

      expect(controller.items.single.id, 'a');
      expect(controller.items.single.toJson(), cached.toJson());
      controller.dispose();
    });

    test('signed-in stream emission replaces items and notifies', () async {
      final controller = build(signedIn: true);
      await controller.bootstrap();

      var notified = false;
      controller.addListener(() => notified = true);

      sync.emit([item('x'), item('y')]);
      await Future<void>.delayed(Duration.zero);

      expect(ids(controller), ['x', 'y']);
      expect(notified, isTrue);
      controller.dispose();
    });

    test(
      'upsert adds optimistically, records the call, and persists',
      () async {
        final controller = build();
        await controller.bootstrap();

        await controller.upsert(item('a'));

        expect(controller.items.single.id, 'a');
        expect(sync.upserts.single.id, 'a');

        final reopened = newController(FakeSpectrumAuthService(), newSync());
        await reopened.bootstrap();
        expect(reopened.items.single.id, 'a');
        controller.dispose();
        reopened.dispose();
      },
    );

    test('delete removes optimistically and records the call', () async {
      final controller = build();
      await controller.bootstrap();
      await controller.upsert(item('a'));
      await controller.upsert(item('b'));

      await controller.delete('a');

      expect(ids(controller), ['b']);
      expect(sync.deletes.single, 'a');
      controller.dispose();
    });

    test(
      'stale-stream guard: emit after sign-out does not change items',
      () async {
        final controller = build(signedIn: true);
        await controller.bootstrap();

        sync.emit([item('x')]);
        await Future<void>.delayed(Duration.zero);
        expect(ids(controller), ['x']);

        await auth.signOut();
        await Future<void>.delayed(Duration.zero);

        sync.emit([item('y'), item('z')]);
        await Future<void>.delayed(Duration.zero);

        expect(ids(controller), ['x']);
        controller.dispose();
      },
    );

    test('bootstrap is idempotent', () async {
      final controller = build(signedIn: true);
      await Future.wait([controller.bootstrap(), controller.bootstrap()]);

      var notified = 0;
      controller.addListener(() => notified++);
      sync.emit([item('x')]);
      await Future<void>.delayed(Duration.zero);

      expect(ids(controller), ['x']);
      expect(notified, 1);
      controller.dispose();
    });

    test('dispose does not throw and stops updates', () async {
      final controller = build(signedIn: true);
      await controller.bootstrap();

      controller.dispose();

      sync.emit([item('x')]);
      await Future<void>.delayed(Duration.zero);
    });

    test('a stream error keeps the last items and does not crash', () async {
      final controller = build(signedIn: true);
      await controller.bootstrap();

      sync.emit([item('x')]);
      await Future<void>.delayed(Duration.zero);
      expect(ids(controller), ['x']);

      final logged = <String>[];
      final original = debugPrint;
      debugPrint = (String? message, {int? wrapWidth}) =>
          logged.add(message ?? '');
      addTearDown(() => debugPrint = original);

      sync.emitError(Exception('permission-denied'));
      await Future<void>.delayed(Duration.zero);

      expect(ids(controller), ['x']);
      expect(
        logged.where(
          (m) => m.contains('${controller.runtimeType} sync stream error'),
        ),
        isNotEmpty,
      );
      controller.dispose();
    });

    test('disposing while bootstrap is in flight does not throw', () async {
      final controller = build(signedIn: true);

      final booting = controller.bootstrap();
      controller.dispose();

      await expectLater(booting, completes);
    });
  });
}
