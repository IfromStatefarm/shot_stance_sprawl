import 'dart:async';

import 'package:flutter/material.dart';
import 'package:upgrader/upgrader.dart';

import '../l10n/app_text.dart';
import '../app_theme.dart';

@immutable
class AppUpdateStatus {
  final bool checking;
  final bool updateRequired;
  final String? installedVersion;
  final String? storeVersion;

  const AppUpdateStatus({
    required this.checking,
    required this.updateRequired,
    this.installedVersion,
    this.storeVersion,
  });

  const AppUpdateStatus.checking()
      : checking = true,
        updateRequired = false,
        installedVersion = null,
        storeVersion = null;
}

abstract class AppUpdateChecker extends ChangeNotifier {
  AppUpdateStatus get status;

  Future<void> start();

  Future<void> openStore();
}

class StoreAppUpdateChecker extends AppUpdateChecker {
  StoreAppUpdateChecker({Upgrader? upgrader})
      : _upgrader = upgrader ??
            Upgrader(
              checkOnResume: true,
              durationUntilAlertAgain: Duration.zero,
            );

  static const _initialCheckTimeout = Duration(seconds: 8);

  final Upgrader _upgrader;
  StreamSubscription<UpgraderState>? _stateSubscription;
  AppUpdateStatus _status = const AppUpdateStatus.checking();
  bool _started = false;
  bool _disposed = false;

  @override
  AppUpdateStatus get status => _status;

  @override
  Future<void> start() async {
    if (_started) return;
    _started = true;
    _stateSubscription = _upgrader.stateStream.listen((_) => _syncStatus());

    try {
      await _upgrader.initialize().timeout(_initialCheckTimeout);
    } catch (error) {
      debugPrint('Store update check failed: $error');
    } finally {
      _syncStatus(finishInitialCheck: true);
    }
  }

  void _syncStatus({bool finishInitialCheck = false}) {
    if (_disposed) return;

    final versionInfo = _upgrader.versionInfo;
    final updateRequired = versionInfo != null &&
        (_status.updateRequired || _upgrader.isUpdateAvailable());
    final next = AppUpdateStatus(
      checking: !finishInitialCheck && versionInfo == null && _status.checking,
      updateRequired: updateRequired,
      installedVersion:
          _upgrader.state.packageInfo?.version ?? _status.installedVersion,
      storeVersion:
          versionInfo?.appStoreVersion?.toString() ?? _status.storeVersion,
    );

    if (next.checking == _status.checking &&
        next.updateRequired == _status.updateRequired &&
        next.installedVersion == _status.installedVersion &&
        next.storeVersion == _status.storeVersion) {
      return;
    }
    _status = next;
    notifyListeners();
  }

  @override
  Future<void> openStore() => _upgrader.sendUserToAppStore();

  @override
  void dispose() {
    _disposed = true;
    unawaited(_stateSubscription?.cancel());
    _upgrader.dispose();
    super.dispose();
  }
}

class BlockingAppUpdateGate extends StatefulWidget {
  final Widget child;
  final AppUpdateChecker? checker;

  const BlockingAppUpdateGate({
    super.key,
    required this.child,
    this.checker,
  });

  @override
  State<BlockingAppUpdateGate> createState() => _BlockingAppUpdateGateState();
}

class _BlockingAppUpdateGateState extends State<BlockingAppUpdateGate> {
  late final AppUpdateChecker _checker;
  late final bool _ownsChecker;

  @override
  void initState() {
    super.initState();
    _ownsChecker = widget.checker == null;
    _checker = widget.checker ?? StoreAppUpdateChecker();
    _checker.addListener(_onStatusChanged);
    unawaited(_checker.start());
  }

  void _onStatusChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _checker.removeListener(_onStatusChanged);
    if (_ownsChecker) _checker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final status = _checker.status;
    if (status.updateRequired) {
      return _UpdateRequiredScreen(
        status: status,
        onUpdate: () => unawaited(_checker.openStore()),
      );
    }
    return widget.child;
  }
}

class _UpdateRequiredScreen extends StatelessWidget {
  final AppUpdateStatus status;
  final VoidCallback onUpdate;

  const _UpdateRequiredScreen({
    required this.status,
    required this.onUpdate,
  });

  @override
  Widget build(BuildContext context) {
    final versionText = status.storeVersion == null
        ? 'A newer version is ready.'
        : 'Version ${status.storeVersion} is ready.';

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: const Color(0xFF090000),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.system_update_alt,
                          size: 64,
                          color: AppBrandColors.red,
                        ),
                        const SizedBox(height: 20),
                        Text(
                          context.tr("Update required"),
                          key: const Key('app-update-title'),
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          context.tr(
                              "{0} Update Snap & Go to keep using the app.",
                              args: [versionText]),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 24),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            key: const Key('app-update-button'),
                            onPressed: onUpdate,
                            icon: const Icon(Icons.open_in_new),
                            label: Text(context.tr("Update now")),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
