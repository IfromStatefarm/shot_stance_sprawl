import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shot_stance_sprawl/core/app_update_gate.dart';

class _FakeAppUpdateChecker extends AppUpdateChecker {
  _FakeAppUpdateChecker(this._status);

  AppUpdateStatus _status;
  bool started = false;
  int openStoreCalls = 0;

  @override
  AppUpdateStatus get status => _status;

  @override
  Future<void> start() async {
    started = true;
  }

  @override
  Future<void> openStore() async {
    openStoreCalls++;
  }

  void setStatus(AppUpdateStatus value) {
    _status = value;
    notifyListeners();
  }
}

void main() {
  testWidgets('allows normal app use when no store update is available',
      (tester) async {
    final checker = _FakeAppUpdateChecker(
      const AppUpdateStatus(
        checking: false,
        updateRequired: false,
        installedVersion: '1.0.0',
        storeVersion: '1.0.0',
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: BlockingAppUpdateGate(
          checker: checker,
          child: const Text('normal app'),
        ),
      ),
    );

    expect(checker.started, isTrue);
    expect(find.text('normal app'), findsOneWidget);
    expect(find.byKey(const Key('app-update-title')), findsNothing);
  });

  testWidgets('blocks the app when a newer store version is available',
      (tester) async {
    final checker = _FakeAppUpdateChecker(
      const AppUpdateStatus(
        checking: false,
        updateRequired: true,
        installedVersion: '1.0.0',
        storeVersion: '1.1.0',
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: BlockingAppUpdateGate(
          checker: checker,
          child: const Text('normal app'),
        ),
      ),
    );

    expect(find.text('normal app'), findsNothing);
    expect(find.text('Update required'), findsOneWidget);
    expect(
      find.text('Version 1.1.0 is ready. Update Snap & Go to keep using the app.'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('app-update-button')));
    await tester.pump();

    expect(checker.openStoreCalls, 1);
    expect(find.text('Update required'), findsOneWidget);
    expect(find.text('normal app'), findsNothing);
  });

  testWidgets('activates the block when a later version check finds an update',
      (tester) async {
    final checker = _FakeAppUpdateChecker(
      const AppUpdateStatus.checking(),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: BlockingAppUpdateGate(
          checker: checker,
          child: const Text('normal app'),
        ),
      ),
    );
    expect(find.text('normal app'), findsOneWidget);

    checker.setStatus(
      const AppUpdateStatus(
        checking: false,
        updateRequired: true,
        installedVersion: '2.0.0',
        storeVersion: '2.0.1',
      ),
    );
    await tester.pump();

    expect(find.text('normal app'), findsNothing);
    expect(find.text('Update required'), findsOneWidget);
  });
}
