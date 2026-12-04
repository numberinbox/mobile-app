import 'dart:async';

import 'package:core/data/network/config/dynamic_url_interceptors.dart';
import 'package:core/presentation/state/failure.dart';
import 'package:core/presentation/state/success.dart';
import 'package:core/utils/app_logger.dart';
import 'package:core/utils/platform_info.dart';
import 'package:core/utils/sentry/sentry_config.dart';
import 'package:core/utils/sentry/sentry_manager.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:jmap_dart_client/jmap/account_id.dart';
import 'package:jmap_dart_client/jmap/core/session/session.dart';
import 'package:jmap_dart_client/jmap/core/user_name.dart';
import 'package:jmap_dart_client/jmap/push/state_change.dart';
import 'package:model/model.dart';
import 'package:rxdart/rxdart.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:tmail_ui_user/features/caching/config/hive_cache_config.dart';
import 'package:tmail_ui_user/features/caching/entries/sentry_configuration_cache.dart';
import 'package:tmail_ui_user/features/caching/extensions/sentry_cache_extensions.dart';
import 'package:tmail_ui_user/features/caching/manager/sentry_configuration_cache_manager.dart';
import 'package:tmail_ui_user/features/home/domain/extensions/session_extensions.dart';
import 'package:tmail_ui_user/features/home/domain/state/get_session_state.dart';
import 'package:tmail_ui_user/features/home/domain/usecases/get_session_interactor.dart';
import 'package:tmail_ui_user/features/home/presentation/home_bindings.dart';
import 'package:tmail_ui_user/features/login/data/network/interceptors/authorization_interceptors.dart';
import 'package:tmail_ui_user/features/login/domain/exceptions/authentication_exception.dart';
import 'package:tmail_ui_user/features/login/domain/state/get_credential_state.dart';
import 'package:tmail_ui_user/features/login/domain/state/get_authenticated_account_state.dart';
import 'package:tmail_ui_user/features/login/domain/state/get_stored_token_oidc_state.dart';
import 'package:tmail_ui_user/features/login/domain/usecases/get_authenticated_account_interactor.dart';
import 'package:tmail_ui_user/features/mailbox_dashboard/presentation/bindings/mailbox_dashboard_bindings.dart';
import 'package:tmail_ui_user/features/push_notification/data/local/fcm_cache_manager.dart';
import 'package:tmail_ui_user/features/push_notification/domain/model/numberinbox_push_message.dart';
import 'package:tmail_ui_user/features/push_notification/presentation/bindings/fcm_interactor_bindings.dart';
import 'package:tmail_ui_user/features/push_notification/presentation/controller/fcm_token_controller.dart';
import 'package:tmail_ui_user/features/push_notification/presentation/controller/push_base_controller.dart';
import 'package:tmail_ui_user/features/push_notification/presentation/extensions/state_change_extension.dart';
import 'package:tmail_ui_user/features/push_notification/presentation/extensions/state_change_merge_extension.dart';
import 'package:tmail_ui_user/features/push_notification/presentation/listener/email_change_listener.dart';
import 'package:tmail_ui_user/features/manage_account/data/local/preferences_setting_manager.dart';
import 'package:tmail_ui_user/features/manage_account/domain/model/preferences/preferences_setting.dart';
import 'package:tmail_ui_user/features/push_notification/presentation/listener/label_change_listener.dart';
import 'package:tmail_ui_user/features/push_notification/presentation/listener/mailbox_change_listener.dart';
import 'package:tmail_ui_user/features/push_notification/presentation/model/state_change_account_filter.dart';
import 'package:tmail_ui_user/features/push_notification/presentation/model/state_change_action_roles.dart';
import 'package:tmail_ui_user/features/push_notification/presentation/services/fcm_service.dart';
import 'package:tmail_ui_user/features/push_notification/presentation/utils/fcm_utils.dart';
import 'package:tmail_ui_user/main/bindings/main_bindings.dart';
import 'package:tmail_ui_user/main/routes/route_navigation.dart';

/// Accumulates payloads and emits one batch after [debounce] of quiet time.
///
/// A burst that never goes quiet still flushes [debounce] after the first
/// payload of the window, so pending cannot grow without a bound.
/// Prefer this over `buffer(debounce)`: that misses the first event on a broadcast stream.
@visibleForTesting
StreamSubscription<Map<String, dynamic>> listenDebouncedBackgroundMessageBatches(
  Stream<Map<String, dynamic>> source,
  void Function(List<Map<String, dynamic>> batch) onBatch,
  void Function(Object error, StackTrace stackTrace) onError, {
  Duration debounce = const Duration(
    milliseconds: FcmUtils.durationBackgroundMessageComing,
  ),
}) {
  final pending = <Map<String, dynamic>>[];
  Timer? trailing;
  Timer? maxWait;

  void flush() {
    trailing?.cancel();
    trailing = null;
    maxWait?.cancel();
    maxWait = null;
    if (pending.isEmpty) return;
    final batch = List.of(pending);
    pending.clear();
    onBatch(batch);
  }

  void cancelTimers() {
    trailing?.cancel();
    trailing = null;
    maxWait?.cancel();
    maxWait = null;
  }

  final subscription = source.listen((payload) {
    pending.add(payload);
    trailing?.cancel();
    trailing = Timer(debounce, flush);
    maxWait ??= Timer(debounce, flush);
  }, onError: onError, onDone: cancelTimers);

  return _OnCancelSubscription<Map<String, dynamic>>(subscription, cancelTimers);
}

class _OnCancelSubscription<T> implements StreamSubscription<T> {
  _OnCancelSubscription(this._inner, this._onCancel);

  final StreamSubscription<T> _inner;
  final void Function() _onCancel;
  var _didCancel = false;

  @override
  Future<void> cancel() {
    if (!_didCancel) {
      _didCancel = true;
      _onCancel();
    }
    return _inner.cancel();
  }

  @override
  void onData(void Function(T data)? handleData) => _inner.onData(handleData);

  @override
  void onError(Function? handleError) => _inner.onError(handleError);

  @override
  void onDone(void Function()? handleDone) => _inner.onDone(handleDone);

  @override
  void pause([Future<void>? resumeSignal]) => _inner.pause(resumeSignal);

  @override
  void resume() => _inner.resume();

  @override
  bool get isPaused => _inner.isPaused;

  @override
  Future<E> asFuture<E>([E? futureValue]) => _inner.asFuture<E>(futureValue);
}

/// Converts each payload on its own. One malformed payload does not drop the rest.
@visibleForTesting
StateChange? mergeBackgroundMessagePayloads(
  List<Map<String, dynamic>> payloads,
) {
  return payloads
      .map((payload) {
        try {
          return FcmUtils.instance.convertFirebaseDataMessageToStateChange(payload);
        } catch (e, st) {
          logError(
            'FcmMessageController::_handleBackgroundMessageBatch',
            exception: e,
            stackTrace: st,
          );
          return null;
        }
      })
      .whereType<StateChange>()
      .mergeAll();
}

class FcmSentryRuntime {
  const FcmSentryRuntime();

  bool get isAvailable => SentryManager.instance.isSentryAvailable;

  Future<void> setReportingConsent(bool? consent) async {
    SentryManager.instance.setSentryReportingConsent(consent);
    await SentryManager.instance.pendingLifecycleTransition;
  }

  Future<void> initialize(SentryConfig sentryConfig) {
    return SentryManager.instance.initializeWithSentryConfig(sentryConfig);
  }

  void setUser(SentryUser user) {
    SentryManager.instance.setUser(user);
  }

  void clearUser() {
    SentryManager.instance.clearUser();
  }
}

class FcmSentrySetupCancellation {
  bool _isCancelled = false;

  bool get isCancelled => _isCancelled;

  void cancel() => _isCancelled = true;
}

enum PlatformPushOutcome { completed, dropped, failed }

/// [unknown] means the check itself failed, for example a storage error. It
/// must not read as signed out, or the user would never hear about the mail.
enum _PushAccountCheck { active, gone, unknown }

class FcmMessageController extends PushBaseController {
  GetAuthenticatedAccountInteractor? _getAuthenticatedAccountInteractor;
  DynamicUrlInterceptors? _dynamicUrlInterceptors;
  AuthorizationInterceptors? _authorizationInterceptors;
  GetSessionInteractor? _getSessionInteractor;
  SentryConfigurationCache? _appliedSentryConfiguration;

  NumberInboxPushMessage? _pendingPlatformPushMessage;
  bool _isForegroundPlatformPush = false;

  FcmMessageController._internal();

  static final FcmMessageController _instance = FcmMessageController._internal();

  static FcmMessageController get instance => _instance;

  @override
  void initialize({AccountId? accountId, Session? session}) {
    try {
      super.initialize(accountId: accountId, session: session);

      _listenTokenStream();
      _listenBackgroundMessageStream();
      _listenForegroundMessageStream();
    } catch (e, st) {
      logError(
        'FcmMessageController::initialize: throw exception',
        exception: e,
        stackTrace: st,
      );
    }
  }

  void _listenForegroundMessageStream() {
    FcmService.instance.foregroundMessageStreamController?.stream.listen(
      (messageData) => handlePushPayload(messageData, isForeground: true),
      onError: (e, st) {
        logError(
          'FcmMessageController::_listenForegroundMessageStream',
          exception: e,
          stackTrace: st,
        );
      },
    );
  }

  void _listenBackgroundMessageStream() {
    final source = FcmService.instance.backgroundMessageStreamController?.stream;
    if (source == null) return;

    bool isPlatformPush(Map<String, dynamic> data) =>
        NumberInboxPushMessage.tryParseFromFcmData(data) != null;

    // Platform pushes must run immediately before the background isolate exits.
    source.where(isPlatformPush).listen(handlePushPayload, onError: (e, st) {
      logError(
        'FcmMessageController::_listenBackgroundMessageStream',
        exception: e,
        stackTrace: st,
      );
    });
    listenDebouncedBackgroundMessageBatches(
      source.where((data) => !isPlatformPush(data)),
      _handleBackgroundMessageBatch,
      (e, st) {
        logError(
          'FcmMessageController::_listenBackgroundMessageStream',
          exception: e,
          stackTrace: st,
        );
      },
    );
  }

  void _listenTokenStream() {
    FcmService.instance.fcmTokenStreamController
      ?.stream
      .debounceTime(const Duration(milliseconds: FcmUtils.durationRefreshToken))
      .listen(
        FcmTokenController.instance.onFcmTokenChanged,
        onError: (e, st) {
          logError(
            'FcmMessageController::_listenTokenStream',
            exception: e,
            stackTrace: st,
          );
        },
      );
  }

  void _handleBackgroundMessageBatch(List<Map<String, dynamic>> payloads) async {
    logTrace('FcmMessageController::_handleBackgroundMessageBatch():payloads = ${payloads.length}');
    final stateChange = mergeBackgroundMessagePayloads(payloads);
    if (stateChange == null) {
      logTrace('FcmMessageController::_handleBackgroundMessageBatch(): stateChange is null');
      return;
    }
    logTrace('FcmMessageController::_handleBackgroundMessageBatch(): stateChange: ${stateChange.toString()}');
    _getAuthenticatedAccount(stateChange: stateChange);
  }

  Future<void> initialAppConfig() async {
    try {
      await MainBindings().dependencies();
      await HiveCacheConfig.instance.setUp();

      HomeBindings().dependencies();
      MailboxDashBoardBindings().dependencies();
      FcmInteractorBindings().dependencies();

      _getInteractorBindings();
    } catch (e, st) {
      logError(
        'FcmMessageController::initialAppConfig: throw exception',
        exception: e,
        stackTrace: st,
      );
      rethrow;
    }
  }

  Future<void> setUpSentryConfiguration({
    SentryConfigurationCacheManager? cacheManager,
    FcmSentryRuntime sentryRuntime = const FcmSentryRuntime(),
    FcmSentrySetupCancellation? cancellation,
  }) async {
    final cancellationToken = cancellation ?? FcmSentrySetupCancellation();
    try {
      await _runSentrySetup(
        cacheManager: cacheManager ??
            getBinding<SentryConfigurationCacheManager>(),
        sentryRuntime: sentryRuntime,
        cancellation: cancellationToken,
      );
    } catch (e, st) {
      await _handleSentrySetupFailure(
        e,
        st,
        cancellationToken,
        sentryRuntime,
      );
    }
  }

  Future<void> _runSentrySetup({
    required SentryConfigurationCacheManager? cacheManager,
    required FcmSentryRuntime sentryRuntime,
    required FcmSentrySetupCancellation cancellation,
  }) async {
    if (await _invalidateSentrySetupIfCancelled(
      cancellation,
      sentryRuntime,
    )) {
      return;
    }
    if (cacheManager == null) {
      logWarning('FcmMessageController::setUpSentryConfiguration: SentryConfigurationCacheManager is null');
      await invalidateSentrySetup(
        cancellation,
        sentryRuntime: sentryRuntime,
      );
      return;
    }

    final configCache = await _loadAllowedSentryConfiguration(cacheManager);
    if (configCache == null || cancellation.isCancelled) {
      await invalidateSentrySetup(
        cancellation,
        sentryRuntime: sentryRuntime,
      );
      return;
    }

    final canReuseSentryRuntime = sentryRuntime.isAvailable &&
        _appliedSentryConfiguration == configCache;
    if (canReuseSentryRuntime) {
      await _refreshRunningSentrySetup(
        cacheManager,
        configCache,
        sentryRuntime,
        cancellation,
      );
      return;
    }

    await _applySentryConfiguration(
      cacheManager,
      configCache,
      sentryRuntime,
      cancellation,
    );
  }

  Future<void> _refreshRunningSentrySetup(
    SentryConfigurationCacheManager cacheManager,
    SentryConfigurationCache configCache,
    FcmSentryRuntime sentryRuntime,
    FcmSentrySetupCancellation cancellation,
  ) async {
    await _restoreSentryUser(cacheManager, sentryRuntime, cancellation);
    if (!await _isSentryConfigurationStillAllowed(
      cacheManager,
      configCache,
      cancellation,
    )) {
      await invalidateSentrySetup(
        cancellation,
        sentryRuntime: sentryRuntime,
      );
    }
  }

  Future<void> _applySentryConfiguration(
    SentryConfigurationCacheManager cacheManager,
    SentryConfigurationCache configCache,
    FcmSentryRuntime sentryRuntime,
    FcmSentrySetupCancellation cancellation,
  ) async {
    await sentryRuntime.setReportingConsent(false);
    _appliedSentryConfiguration = null;
    if (await _invalidateSentrySetupIfCancelled(
      cancellation,
      sentryRuntime,
    )) {
      return;
    }

    await _restoreSentryUser(cacheManager, sentryRuntime, cancellation);
    if (await _invalidateSentrySetupIfCancelled(
      cancellation,
      sentryRuntime,
    )) {
      return;
    }

    await sentryRuntime.initialize(configCache.toSentryConfig());
    if (!await _isSentryConfigurationStillAllowed(
      cacheManager,
      configCache,
      cancellation,
    )) {
      await invalidateSentrySetup(
        cancellation,
        sentryRuntime: sentryRuntime,
      );
      return;
    }

    await sentryRuntime.setReportingConsent(true);
    if (await _invalidateSentrySetupIfCancelled(
      cancellation,
      sentryRuntime,
    )) {
      return;
    }
    if (sentryRuntime.isAvailable) {
      _appliedSentryConfiguration = configCache;
    }
  }

  Future<bool> _invalidateSentrySetupIfCancelled(
    FcmSentrySetupCancellation cancellation,
    FcmSentryRuntime sentryRuntime,
  ) async {
    if (!cancellation.isCancelled) return false;
    await invalidateSentrySetup(
      cancellation,
      sentryRuntime: sentryRuntime,
    );
    return true;
  }

  Future<SentryConfigurationCache?> _loadAllowedSentryConfiguration(
    SentryConfigurationCacheManager cacheManager,
  ) async {
    final SentryConfigurationCache configCache;
    try {
      configCache = await cacheManager.getSentryConfiguration();
    } catch (e) {
      logWarning('FcmMessageController::setUpSentryConfiguration: SentryConfiguration not cached: $e');
      return null;
    }

    if (!configCache.isAvailable) {
      logWarning('FcmMessageController::setUpSentryConfiguration: SentryConfiguration is not available');
      return null;
    }
    if (!configCache.isReportingAllowed) {
      logTrace('FcmMessageController::setUpSentryConfiguration: Sentry reporting is not allowed');
      return null;
    }
    return configCache;
  }

  Future<void> _restoreSentryUser(
    SentryConfigurationCacheManager cacheManager,
    FcmSentryRuntime sentryRuntime,
    FcmSentrySetupCancellation cancellation,
  ) async {
    sentryRuntime.clearUser();
    try {
      final userCache = await cacheManager.getSentryUser();
      if (!cancellation.isCancelled) {
        sentryRuntime.setUser(userCache.toSentryUser());
      }
    } catch (e) {
      logTrace('FcmMessageController::setUpSentryConfiguration: Sentry user not cached: $e');
      // Acceptable — Sentry will start without user context
    }
  }

  Future<bool> _isSentryConfigurationStillAllowed(
    SentryConfigurationCacheManager cacheManager,
    SentryConfigurationCache expectedConfig,
    FcmSentrySetupCancellation cancellation,
  ) async {
    if (cancellation.isCancelled) return false;
    final latestConfig = await cacheManager.getSentryConfiguration();
    if (cancellation.isCancelled) return false;
    if (!latestConfig.isAvailable) return false;
    if (!latestConfig.isReportingAllowed) return false;
    return latestConfig == expectedConfig;
  }

  Future<void> _handleSentrySetupFailure(
    Object error,
    StackTrace stackTrace,
    FcmSentrySetupCancellation cancellation,
    FcmSentryRuntime sentryRuntime,
  ) async {
    try {
      await invalidateSentrySetup(
        cancellation,
        sentryRuntime: sentryRuntime,
      );
    } catch (invalidationError, invalidationStackTrace) {
      logError(
        'FcmMessageController::setUpSentryConfiguration: Cannot invalidate failed setup',
        exception: invalidationError,
        stackTrace: invalidationStackTrace,
      );
    }
    logError(
      'FcmMessageController::setUpSentryConfiguration: throw exception',
      exception: error,
      stackTrace: stackTrace,
    );
  }

  Future<void> invalidateSentrySetup(
    FcmSentrySetupCancellation cancellation, {
    FcmSentryRuntime sentryRuntime = const FcmSentryRuntime(),
  }) {
    cancellation.cancel();
    _appliedSentryConfiguration = null;
    sentryRuntime.clearUser();
    return sentryRuntime.setReportingConsent(false);
  }

  void _getInteractorBindings() {
    _getAuthenticatedAccountInteractor = getBinding<GetAuthenticatedAccountInteractor>();
    _dynamicUrlInterceptors = getBinding<DynamicUrlInterceptors>();
    _authorizationInterceptors = getBinding<AuthorizationInterceptors>();
    _getSessionInteractor = getBinding<GetSessionInteractor>();

    FcmTokenController.instance.initialBindingInteractor();
  }

  void _getAuthenticatedAccount({required StateChange stateChange}) {
    if (_getAuthenticatedAccountInteractor != null) {
      consumeState(_getAuthenticatedAccountInteractor!.execute(stateChange: stateChange));
    } else {
      logTrace(
        'GetAuthenticatedAccountInteractor is null',
      );
    }
  }

  /// Entry point for pushes produced by the NumberInbox platform API
  /// (FCM `data` fields: schemaVersion, eventType, deliveryId,
  /// stalwartAccountId, emailId).
  ///
  /// The payload has no JMAP state string, so after the authenticated account
  /// is resolved the listener receives a token from [FcmUtils.createPlatformPushState];
  /// authoritative state is then fetched from
  /// the server through the existing change listeners.
  ///
  /// The returned future completes once the account, the session and the
  /// dispatch have been processed: the Android background callback awaits it
  /// because the OS may tear the isolate down as soon as the callback returns.
  Future<PlatformPushOutcome> handlePushPayload(Map<String, dynamic> payloadData, {bool isForeground = false, bool displayNotification = true}) async {
    try {
      final pushMessage = NumberInboxPushMessage.tryParseFromFcmData(payloadData);
      if (pushMessage == null) {
        logTrace('FcmMessageController::handlePushPayload(): payload is not a NumberInbox push: ${payloadData.keys.toList()}');
        return PlatformPushOutcome.dropped;
      }
      logTrace('FcmMessageController::handlePushPayload(): pushMessage: $pushMessage');

      _getInteractorBindings();
      if (_getAuthenticatedAccountInteractor == null) {
        logTrace('FcmMessageController::handlePushPayload(): GetAuthenticatedAccountInteractor is null');
        return PlatformPushOutcome.failed;
      }

      if (await _shouldSkipPlatformPush(pushMessage)) {
        return PlatformPushOutcome.dropped;
      }

      _pendingPlatformPushMessage = pushMessage;
      _isForegroundPlatformPush = isForeground;
      final dispatched = await _resolvePlatformPushAccountAndDispatch(
        pushMessage: pushMessage,
        isForeground: isForeground, displayNotification: displayNotification);
      if (dispatched == PlatformPushOutcome.completed) {
        // Only completed effects are recorded: a failed fetch can retry
        // when FCM redelivers the same event later.
        await _recordPlatformPushProcessed(pushMessage);
      }
      return dispatched;
    } catch (e, st) {
      _dropPendingPlatformPush();
      logError(
        'FcmMessageController::handlePushPayload: throw exception',
        exception: e,
        stackTrace: st,
      );
      return PlatformPushOutcome.failed;
    }
  }

  /// Guards the receive path so an at-least-once FCM redelivery of the same
  /// `(native account id, deliveryId)` event does not repeat the mail
  /// fetch, notification or navigation effects. When the marker store is
  /// unavailable the push is processed anyway: dedup must never silently
  /// discard unseen mail.
  Future<bool> _shouldSkipPlatformPush(NumberInboxPushMessage pushMessage) async {
    final fcmCacheManager = _getDeliveryDedupCacheManager();
    if (fcmCacheManager == null) {
      return false;
    }
    try {
      final alreadyProcessed = await fcmCacheManager.hasProcessedDelivery(
        stalwartAccountId: pushMessage.stalwartAccountId,
        deliveryId: pushMessage.deliveryId,
      );
      if (alreadyProcessed) {
        logTrace('FcmMessageController::_shouldSkipPlatformPush: the platform push event was already processed (deliveryId: ${pushMessage.deliveryId}), drop it');
      }
      return alreadyProcessed;
    } catch (e, st) {
      logError(
        'FcmMessageController::_shouldSkipPlatformPush: the delivery dedup lookup failed, process the push anyway',
        exception: e,
        stackTrace: st,
      );
      return false;
    }
  }

  Future<void> _recordPlatformPushProcessed(NumberInboxPushMessage pushMessage) async {
    final fcmCacheManager = _getDeliveryDedupCacheManager();
    if (fcmCacheManager == null) {
      return;
    }
    try {
      await fcmCacheManager.recordProcessedDelivery(
        stalwartAccountId: pushMessage.stalwartAccountId,
        deliveryId: pushMessage.deliveryId,
      );
    } catch (e, st) {
      // A dedup write failure must not fail the push callback: the event
      // stays unrecorded so the next redelivery can retry the effects.
      logError(
        'FcmMessageController::_recordPlatformPushProcessed: the delivery dedup write failed',
        exception: e,
        stackTrace: st,
      );
    }
  }

  FCMCacheManager? _getDeliveryDedupCacheManager() {
    try {
      return Get.isRegistered<FCMCacheManager>()
          ? Get.find<FCMCacheManager>()
          : null;
    } catch (e) {
      logTrace('FcmMessageController::_getDeliveryDedupCacheManager: FCMCacheManager is unavailable, dedup is disabled');
      return null;
    }
  }

  /// Resolves authentication separately from retriable processing failures.
  Future<PlatformPushOutcome> _resolvePlatformPushAccountAndDispatch({
    required NumberInboxPushMessage pushMessage,
    required bool isForeground,
    required bool displayNotification
  }) async {
    final accountViewState = await _getAuthenticatedAccountInteractor!.execute().last;
    return await accountViewState.fold(
      (failure) async {
        handleFailureViewState(failure);
        if (_isSignedOutFailure(failure)) return PlatformPushOutcome.dropped;
        _dropPendingPlatformPush();
        return PlatformPushOutcome.failed;
      },
      (success) async {
        if (success is GetCredentialViewState) {
          return _handleGetAccountByBasicAuthSuccess(
            success,
            pushMessage: pushMessage,
            isForeground: isForeground, displayNotification: displayNotification);
        } else if (success is GetStoredTokenOidcSuccess) {
          return _handleGetAccountByOidcSuccess(
            success,
            pushMessage: pushMessage,
            isForeground: isForeground, displayNotification: displayNotification);
        } else {
          logTrace('FcmMessageController::_resolvePlatformPushAccountAndDispatch: no authenticated account found');
          _dropPendingPlatformPush();
          return PlatformPushOutcome.dropped;
        }
      },
    );
  }

  @visibleForTesting
  void resetPendingPlatformPushForTesting() {
    _pendingPlatformPushMessage = null;
    _isForegroundPlatformPush = false;
  }

  void _dropPendingPlatformPush() {
    _pendingPlatformPushMessage = null;
    _isForegroundPlatformPush = false;
  }

  bool _isPlatformPushForAccount(NumberInboxPushMessage pushMessage, AccountId accountId) {
    final matches = accountId.id.value == pushMessage.stalwartAccountId;
    if (!matches) {
      logTrace('FcmMessageController::_isPlatformPushForAccount: the platform push belongs to another account (${pushMessage.stalwartAccountId} != ${accountId.id.value}), drop it');
    }
    return matches;
  }

  bool _isSignedOutFailure(Failure failure) {
    final exception = failure is FeatureFailure ? failure.exception : null;
    return exception is NotFoundAuthenticatedAccountException
        || exception is NotFoundAuthenticationInfoCache
        || exception is NotFoundStoredTokenException
        || exception is BadCredentials
        || exception is InvalidBaseUrl;
  }

  /// Re-resolves the active authenticated account and checks that the
  /// platform push still belongs to it.
  Future<_PushAccountCheck> _checkPushAccount(NumberInboxPushMessage pushMessage) async {
    final getAuthenticatedAccountInteractor = _getAuthenticatedAccountInteractor;
    if (getAuthenticatedAccountInteractor == null) {
      logTrace('FcmMessageController::_checkPushAccount: GetAuthenticatedAccountInteractor is null');
      return _PushAccountCheck.unknown;
    }
    try {
      final accountViewState = await getAuthenticatedAccountInteractor.execute().last;
      return await accountViewState.fold(
        (failure) {
          logTrace('FcmMessageController::_checkPushAccount: account lookup failed (${failure.runtimeType})');
          return _isSignedOutFailure(failure)
              ? _PushAccountCheck.gone
              : _PushAccountCheck.unknown;
        },
        (success) {
          final accountId = success is GetCredentialViewState
              ? success.personalAccount.accountId
              : success is GetStoredTokenOidcSuccess
                  ? success.personalAccount.accountId
                  : null;
          return accountId != null && _isPlatformPushForAccount(pushMessage, accountId)
              ? _PushAccountCheck.active
              : _PushAccountCheck.gone;
        },
      );
    } catch (e, st) {
      logError(
        'FcmMessageController::_checkPushAccount: account re-check failed',
        exception: e,
        stackTrace: st,
      );
      return _PushAccountCheck.unknown;
    }
  }

  /// Only a completed pipeline may receive a dedup marker.
  Future<PlatformPushOutcome> _dispatchPlatformPushAction({
    required NumberInboxPushMessage pushMessage,
    required String apiUrl,
    required AccountId accountId,
    required UserName userName,
    required bool isForeground,
    required bool displayNotification,
    required Session session,
  }) async {
    try {
      _dropPendingPlatformPush();
      _dynamicUrlInterceptors?.changeBaseUrl(apiUrl);
      final pushState = FcmUtils.createPlatformPushState();

      // The native iOS extension owns background delivery and its keychain
      // cursor. Dart may refresh that cursor only for foreground synchronization.
      if (!isForeground && PlatformInfo.isIOS) return PlatformPushOutcome.completed;

      if (!isForeground) {
        // Background pushes are awaited end to end: the Android background
        // isolate may be torn down as soon as the FCM callback returns, so
        // the JMAP fetch and the notification work must have completed by
        // then.
        final completed = await EmailChangeListener.instance.processPlatformPushNotification(
          newState: pushState,
          accountId: accountId,
          userName: userName,
          session: session,
          displayNotification: displayNotification,
          isAccountStillActive: () async =>
              await _checkPushAccount(pushMessage) == _PushAccountCheck.active);
        if (completed) return PlatformPushOutcome.completed;
        // A sign-out during the fetch is a drop: no fallback for that phone.
        return await _checkPushAccount(pushMessage) == _PushAccountCheck.gone
            ? PlatformPushOutcome.dropped
            : PlatformPushOutcome.failed;
      }

      final completed = await EmailChangeListener.instance.processForegroundPlatformPushNotification(
        newState: pushState,
        accountId: accountId,
        userName: userName,
        session: session);
      return completed ? PlatformPushOutcome.completed : PlatformPushOutcome.failed;
    } catch (e, st) {
      logError(
        'FcmMessageController::_dispatchPlatformPushAction: the platform push dispatch failed',
        exception: e,
        stackTrace: st,
      );
      _dropPendingPlatformPush();
      return PlatformPushOutcome.failed;
    }
  }

  Future<PlatformPushOutcome> _handleGetAccountByOidcSuccess(
    GetStoredTokenOidcSuccess storedTokenOidcSuccess,
    {
      NumberInboxPushMessage? pushMessage,
      bool isForeground = false,
      bool displayNotification = true
    }
  ) async {
    _dynamicUrlInterceptors?.setJmapUrl(storedTokenOidcSuccess.baseUrl.toString());
    _authorizationInterceptors?.setTokenAndAuthorityOidc(
      newToken: storedTokenOidcSuccess.tokenOidc,
      newConfig: storedTokenOidcSuccess.oidcConfiguration,
    );
    if (PlatformInfo.isAndroid) {
      _dynamicUrlInterceptors?.changeBaseUrl(storedTokenOidcSuccess.baseUrl.toString());
      if (pushMessage != null) {
        return await _getSessionActionAndWait(
          stateChange: null,
          pushMessage: pushMessage,
          isForeground: isForeground, displayNotification: displayNotification);
      } else {
        _getSessionAction(stateChange: storedTokenOidcSuccess.stateChange);
        return PlatformPushOutcome.completed;
      }
    } else {
      return await _dispatchPushOnNonAndroid(
        apiUrl: storedTokenOidcSuccess.personalAccount.apiUrl,
        accountId: storedTokenOidcSuccess.personalAccount.accountId,
        username: storedTokenOidcSuccess.personalAccount.userName,
        stateChange: storedTokenOidcSuccess.stateChange,
        pushMessage: pushMessage,
        isForeground: isForeground,
        displayNotification: displayNotification,
      );
    }
  }

  Future<PlatformPushOutcome> _handleGetAccountByBasicAuthSuccess(
    GetCredentialViewState credentialViewState,
    {
      NumberInboxPushMessage? pushMessage,
      bool isForeground = false,
      bool displayNotification = true
    }
  ) async {
    _dynamicUrlInterceptors?.setJmapUrl(credentialViewState.baseUrl.toString());
    _authorizationInterceptors?.setBasicAuthorization(
      credentialViewState.userName,
      credentialViewState.password,
    );
    if (PlatformInfo.isAndroid) {
      _dynamicUrlInterceptors?.changeBaseUrl(credentialViewState.baseUrl.toString());
      if (pushMessage != null) {
        return await _getSessionActionAndWait(
          stateChange: null,
          pushMessage: pushMessage,
          isForeground: isForeground, displayNotification: displayNotification);
      } else {
        _getSessionAction(stateChange: credentialViewState.stateChange);
        return PlatformPushOutcome.completed;
      }
    } else {
      return await _dispatchPushOnNonAndroid(
        apiUrl: credentialViewState.personalAccount.apiUrl,
        accountId: credentialViewState.personalAccount.accountId,
        username: credentialViewState.personalAccount.userName,
        stateChange: credentialViewState.stateChange,
        pushMessage: pushMessage,
        isForeground: isForeground,
        displayNotification: displayNotification,
      );
    }
  }

  Future<PlatformPushOutcome> _dispatchPushOnNonAndroid({
    required String? apiUrl,
    required AccountId? accountId,
    required UserName? username,
    required StateChange? stateChange,
    NumberInboxPushMessage? pushMessage,
    bool isForeground = false,
    bool displayNotification = true,
  }) async {
    final platformPushMessage = pushMessage;
    if (platformPushMessage != null) {
      if (accountId == null || username == null) {
        logTrace('FcmMessageController::_dispatchPushOnNonAndroid: account id or username is null, drop the platform push');
        return PlatformPushOutcome.dropped;
      }
      if (!_isPlatformPushForAccount(platformPushMessage, accountId)) {
        return PlatformPushOutcome.dropped;
      }
      // Route the platform push through the session funnel (Android and
      // desktop) so the dispatch always has the resolved JMAP session.
      if (apiUrl != null) {
        _dynamicUrlInterceptors?.changeBaseUrl(apiUrl);
      }
      return await _getSessionActionAndWait(
        stateChange: null,
        pushMessage: platformPushMessage,
        isForeground: isForeground, displayNotification: displayNotification);
    }
    _dynamicUrlInterceptors?.changeBaseUrl(apiUrl);
    final canPush = accountId != null && username != null && stateChange != null;
    if (!canPush) {
      logTrace('FcmMessageController::_dispatchPushOnNonAndroid: accountId or username or stateChange is null');
      return PlatformPushOutcome.dropped;
    }
    _pushActionFromRemoteMessageBackground(
      accountId: accountId,
      userName: username,
      stateChange: stateChange,
    );
    return PlatformPushOutcome.completed;
  }

  /// Resolves the JMAP session and awaits all platform push effects.
  Future<PlatformPushOutcome> _getSessionActionAndWait({
    StateChange? stateChange,
    required NumberInboxPushMessage pushMessage,
    bool isForeground = false,
    bool displayNotification = true,
  }) async {
    final getSessionInteractor = _getSessionInteractor;
    if (getSessionInteractor == null) {
      logTrace('FcmMessageController::_getSessionActionAndWait: GetSessionInteractor is null');
      _dropPendingPlatformPush();
      return PlatformPushOutcome.failed;
    }
    final sessionViewState = await getSessionInteractor.execute(stateChange: stateChange).last;
    return await sessionViewState.fold(
      (failure) async {
        handleFailureViewState(failure);
        return PlatformPushOutcome.failed;
      },
      (success) async {
        if (success is GetSessionSuccess) {
          return _handleGetSessionSuccess(
            success,
            pushMessage: pushMessage,
            isForeground: isForeground, displayNotification: displayNotification);
        } else {
          _dropPendingPlatformPush();
          return PlatformPushOutcome.failed;
        }
      },
    );
  }

  void _getSessionAction({StateChange? stateChange}) {
    if (_getSessionInteractor != null) {
      consumeState(_getSessionInteractor!.execute(stateChange: stateChange));
    } else {
      logTrace('FcmMessageController::_getSessionAction: _getSessionInteractor is null');
    }
  }

  /// Account drops remain distinct from retriable session/dispatch failures.
  Future<PlatformPushOutcome> _handleGetSessionSuccess(
    GetSessionSuccess success,
    {
      NumberInboxPushMessage? pushMessage,
      bool isForeground = false,
      bool displayNotification = true
    }
  ) async {
    try {
      final apiUrl = success.session.getQualifiedApiUrl(baseUrl: _dynamicUrlInterceptors?.jmapUrl);

      if (apiUrl.isEmpty) {
        logTrace(
          'FcmMessageController::_handleGetSessionSuccess: Api url is empty',
        );
        return PlatformPushOutcome.failed;
      }

      // A platform push carries its own context end to end so overlapping
      // pushes for different accounts never overwrite each other's pending
      // work; only legacy flows still consult the shared pending fields.
      final platformPushMessage = pushMessage ?? _pendingPlatformPushMessage;
      final isForegroundPlatformPush = pushMessage != null
          ? isForeground
          : _isForegroundPlatformPush;
      if (platformPushMessage != null) {
        final accountId = success.session.accountId;
        if (!_isPlatformPushForAccount(platformPushMessage, accountId)) {
          _dropPendingPlatformPush();
          return PlatformPushOutcome.dropped;
        }
        // The session fetch is asynchronous: a sign-out or an account switch
        // can complete while it is in flight. Re-verify that the active
        // account is still the account the push belongs to before spending
        // any mail fetch or notification work on it.
        final accountCheck = await _checkPushAccount(platformPushMessage);
        if (accountCheck != _PushAccountCheck.active) {
          _dropPendingPlatformPush();
          return accountCheck == _PushAccountCheck.gone
              ? PlatformPushOutcome.dropped
              : PlatformPushOutcome.failed;
        }
        return await _dispatchPlatformPushAction(
          pushMessage: platformPushMessage,
          apiUrl: apiUrl,
          accountId: accountId,
          userName: success.session.username,
          isForeground: isForegroundPlatformPush,
          displayNotification: displayNotification,
          session: success.session);
      }

      final stateChange = success.stateChange;

      if (stateChange != null) {
        _dynamicUrlInterceptors?.changeBaseUrl(apiUrl);

        unawaited(_pushWithDelegatedAccounts(success.session, stateChange));
        return PlatformPushOutcome.completed;
      } else {
        logTrace(
          'FcmMessageController::_handleGetSessionSuccess: state change is null',
        );
        return PlatformPushOutcome.dropped;
      }
    } catch (e, st) {
      _dropPendingPlatformPush();
      logError(
        'FcmMessageController::_handleGetSessionSuccess:',
        exception: e,
        stackTrace: st,
      );
      return PlatformPushOutcome.failed;
    }
  }

  /// Android reads the session, so it also keeps the delegated accounts it lists while delegation is on.
  Future<void> _pushWithDelegatedAccounts(Session session, StateChange stateChange) async {
    var settings = PreferencesSetting.initial();
    try {
      settings = await getBinding<PreferencesSettingManager>()?.loadPreferences() ?? settings;
    } catch (e, st) {
      logWarning('FcmMessageController::_pushWithDelegatedAccounts: $e | $st');
    }
    _pushActionFromRemoteMessageBackground(
      accountId: session.accountId,
      userName: session.username,
      stateChange: stateChange,
      session: session,
      delegatedAccountIds: notifiedDelegatedAccountIds(session, settings),
    );
  }

  void _pushActionFromRemoteMessageBackground({
    required AccountId accountId,
    required UserName userName,
    required StateChange stateChange,
    Session? session,
    Set<AccountId> delegatedAccountIds = const {},
  }) {
    final filter = StateChangeAccountFilter(
      personalAccountId: accountId,
      delegatedAccountIds: delegatedAccountIds,
      includeDelegated: delegatedAccountIds.isNotEmpty,
    );
    for (final changedAccountId in filter.accountsToProcess(stateChange)) {
      final mapTypeState = stateChange.getMapTypeState(changedAccountId);
      if (mapTypeState.isEmpty) continue;
      logTrace('FcmMessageController::_pushActionFromRemoteMessageBackground: Mapping type state to action ${mapTypeState.toString()}');
      mappingTypeStateToAction(
        mapTypeState,
        changedAccountId,
        userName,
        emailChangeListener: EmailChangeListener.instance,
        mailboxChangeListener: MailboxChangeListener.instance,
        labelChangeListener: LabelChangeListener.instance,
        isForeground: false,
        session: session,
        roles: StateChangeActionRoles(
          updateDeliveryAndNotifications: filter.shouldKeepDelivery(changedAccountId),
          storeOfflineBodies: filter.shouldStoreOfflineBodies(changedAccountId),
        ),
      );
    }
  }

  @override
  void handleFailureViewState(Failure failure) {
    log('FcmMessageController::_handleFailureViewState(): $failure');
    if (failure is GetStoredTokenOidcFailure) {
      logTrace('FcmMessageController::GetStoredTokenOidcFailure: Get stored token oidc is failed');
    } else if (failure is GetSessionFailure) {
      logTrace('FcmMessageController::GetSessionFailure: Get session is failed');
    } else if (failure is GetCredentialFailure || failure is GetAuthenticatedAccountFailure) {
      logTrace('FcmMessageController::GetCredential/GetAuthenticatedAccount Failure: an account is not authenticated, drop the pending platform push');
      _pendingPlatformPushMessage = null;
      _isForegroundPlatformPush = false;
    }
  }

  @override
  void handleSuccessViewState(Success success) {
    log('FcmMessageController::_handleSuccessViewState(): $success');
    if (success is GetSessionSuccess) {
      unawaited(_handleGetSessionSuccess(success));
    } else if (success is GetStoredTokenOidcSuccess) {
      unawaited(_handleGetAccountByOidcSuccess(success));
    } else if (success is GetCredentialViewState) {
      unawaited(_handleGetAccountByBasicAuthSuccess(success));
    }
  }
}
