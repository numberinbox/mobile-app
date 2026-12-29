import 'dart:async';
import 'package:core/core.dart';
import 'package:flutter/services.dart' as services;
import 'package:contact/contact/model/capability_contact.dart';
import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:forward/forward/capability_forward.dart';
import 'package:get/get.dart';
import 'package:jmap_dart_client/jmap/account_id.dart';
import 'package:jmap_dart_client/jmap/core/capability/capability_identifier.dart';
import 'package:jmap_dart_client/jmap/core/session/session.dart';
import 'package:model/model.dart';
import 'package:rule_filter/rule_filter/capability_rule_filter.dart';
import 'package:tmail_ui_user/features/base/before_reconnect_manager.dart';
import 'package:tmail_ui_user/features/base/sentry_session_cleanup.dart';
import 'package:tmail_ui_user/features/base/mixin/emit_state_mixin.dart';
import 'package:tmail_ui_user/features/base/extensions/discard_web_composers_on_logout_extension.dart';
import 'package:tmail_ui_user/features/base/extensions/handle_company_server_login_info_extension.dart';
import 'package:tmail_ui_user/features/base/mixin/logout_mixin.dart';
import 'package:tmail_ui_user/features/delegation/presentation/cleanup_ended_delegations.dart';
import 'package:tmail_ui_user/features/delegation/presentation/utils/sign_in_email_link.dart';
import 'package:tmail_ui_user/features/delegation/presentation/providers/delegation_session_cleanup.dart';
import 'package:tmail_ui_user/features/base/mixin/popup_context_menu_action_mixin.dart';
import 'package:tmail_ui_user/features/caching/caching_manager.dart';
import 'package:tmail_ui_user/features/delegation/presentation/bridge/active_account_source.dart';
import 'package:tmail_ui_user/features/email/presentation/bindings/mdn_interactor_bindings.dart';
import 'package:tmail_ui_user/features/home/domain/extensions/session_extensions.dart';
import 'package:tmail_ui_user/features/login/data/network/config/oidc_constant.dart';
import 'package:tmail_ui_user/features/login/data/network/interceptors/authorization_interceptors.dart';
import 'package:tmail_ui_user/features/login/domain/exceptions/logout_exception.dart';
import 'package:tmail_ui_user/features/login/domain/state/get_company_server_login_info_state.dart';
import 'package:tmail_ui_user/features/login/domain/usecases/delete_authority_oidc_interactor.dart';
import 'package:tmail_ui_user/features/login/domain/usecases/delete_credential_interactor.dart';
import 'package:tmail_ui_user/features/login/domain/usecases/get_company_server_login_info_interactor.dart';
import 'package:tmail_ui_user/features/login/presentation/login_form_type.dart';
import 'package:tmail_ui_user/features/login/presentation/model/login_arguments.dart';
import 'package:tmail_ui_user/features/mailbox_dashboard/presentation/bindings/contact_autocomplete_bindings.dart';
import 'package:tmail_ui_user/features/mailbox_dashboard/presentation/bindings/tmail_autocomplete_bindings.dart';
import 'package:tmail_ui_user/features/manage_account/data/local/language_cache_manager.dart';
import 'package:tmail_ui_user/features/manage_account/domain/state/log_out_oidc_state.dart';
import 'package:tmail_ui_user/features/manage_account/domain/usecases/log_out_oidc_interactor.dart';
import 'package:tmail_ui_user/features/manage_account/presentation/email_rules/bindings/email_rules_interactor_bindings.dart';
import 'package:tmail_ui_user/features/manage_account/presentation/forward/bindings/forwarding_interactors_bindings.dart';
import 'package:tmail_ui_user/features/push_notification/data/extensions/web_socket_push_availability_extension.dart';
import 'package:tmail_ui_user/features/push_notification/domain/exceptions/fcm_exception.dart';
import 'package:tmail_ui_user/features/push_notification/domain/exceptions/web_socket_exceptions.dart';
import 'package:tmail_ui_user/features/push_notification/domain/state/destroy_firebase_registration_state.dart';
import 'package:tmail_ui_user/features/push_notification/domain/state/get_stored_firebase_registration_state.dart';
import 'package:tmail_ui_user/features/push_notification/domain/usecases/get_stored_firebase_registration_interactor.dart';
import 'package:tmail_ui_user/features/push_notification/domain/usecases/revoke_platform_fcm_registration_interactor.dart';
import 'package:tmail_ui_user/features/composer/presentation/manager/attachment_keyword_config_manager.dart';
import 'package:tmail_ui_user/features/push_notification/presentation/bindings/fcm_interactor_bindings.dart';
import 'package:tmail_ui_user/features/push_notification/presentation/notifier/fcm_bindings_registration_notifier.dart';
import 'package:tmail_ui_user/main/providers/app_provider_container.dart';
import 'package:tmail_ui_user/features/push_notification/presentation/bindings/web_socket_interactor_bindings.dart';
import 'package:tmail_ui_user/features/push_notification/presentation/config/fcm_configuration.dart';
import 'package:tmail_ui_user/features/push_notification/presentation/controller/fcm_message_controller.dart';
import 'package:tmail_ui_user/features/push_notification/presentation/controller/fcm_token_controller.dart';
import 'package:tmail_ui_user/features/push_notification/presentation/controller/web_socket_controller.dart';
import 'package:tmail_ui_user/features/push_notification/presentation/notification/local_notification_manager.dart';
import 'package:tmail_ui_user/features/push_notification/presentation/services/fcm_receiver.dart';
import 'package:tmail_ui_user/features/push_notification/presentation/services/fcm_service.dart';
import 'package:tmail_ui_user/main/bindings/network/binding_tag.dart';
import 'package:tmail_ui_user/main/error/capability_validator.dart';
import 'package:tmail_ui_user/main/exceptions/remote/authentication_exception.dart';
import 'package:tmail_ui_user/main/exceptions/remote/method_level_exception.dart';
import 'package:tmail_ui_user/main/exceptions/remote/network_exception.dart';
import 'package:tmail_ui_user/main/localizations/app_localizations.dart';
import 'package:tmail_ui_user/main/routes/app_routes.dart';
import 'package:tmail_ui_user/main/routes/route_navigation.dart';
import 'package:tmail_ui_user/main/utils/app_config.dart';
import 'package:tmail_ui_user/main/universal_import/html_stub.dart' as html;
import 'package:tmail_ui_user/main/utils/toast_manager.dart';
import 'package:tmail_ui_user/features/base/urgent_exception_handler.dart';
import 'package:tmail_ui_user/main/utils/twake_app_manager.dart';
import 'package:uuid/uuid.dart';

abstract class BaseController extends GetxController
    with PopupContextMenuActionMixin, LogoutMixin, EmitStateMixin
    implements UrgentExceptionHandler {

  final CachingManager cachingManager = Get.find<CachingManager>();
  final LanguageCacheManager languageCacheManager = Get.find<LanguageCacheManager>();
  final AuthorizationInterceptors authorizationInterceptors = Get.find<AuthorizationInterceptors>();
  final AuthorizationInterceptors authorizationIsolateInterceptors = Get.find<AuthorizationInterceptors>(tag: BindingTag.isolateTag);
  final DynamicUrlInterceptors dynamicUrlInterceptors = Get.find<DynamicUrlInterceptors>();
  final DeleteCredentialInteractor deleteCredentialInteractor = Get.find<DeleteCredentialInteractor>();
  final LogoutOidcInteractor logoutOidcInteractor = Get.find<LogoutOidcInteractor>();
  final DeleteAuthorityOidcInteractor deleteAuthorityOidcInteractor = Get.find<DeleteAuthorityOidcInteractor>();
  final AppToast appToast = Get.find<AppToast>();
  final ImagePaths imagePaths = Get.find<ImagePaths>();
  final ResponsiveUtils responsiveUtils = Get.find<ResponsiveUtils>();
  final Uuid uuid = Get.find<Uuid>();
  final ToastManager toastManager = Get.find<ToastManager>();
  final TwakeAppManager twakeAppManager = Get.find<TwakeAppManager>();

  bool _isFcmEnabled = false;

  GetStoredFirebaseRegistrationInteractor? _getStoredFirebaseRegistrationInteractor;
  RevokePlatformFcmRegistrationInteractor? _destroyFirebaseRegistrationInteractor;
  GetCompanyServerLoginInfoInteractor? getCompanyServerLoginInfoInteractor;

  StreamSubscription<html.Event>? _onBeforeUnloadBrowserSubscription;
  StreamSubscription<html.Event>? _onUnloadBrowserSubscription;

  final viewState = Rx<Either<Failure, Success>>(Right(UIState.idle));
  FpsCallback? fpsCallback;

  @override
  void onReady() {
    super.onReady();
    if (PlatformInfo.isWeb) {
      _triggerBrowserReloadListener();
    }
  }

  void _triggerBrowserReloadListener() {
    _onBeforeUnloadBrowserSubscription =
        html.window.onBeforeUnload.listen(onBeforeUnloadBrowserListener);
    _onUnloadBrowserSubscription =
        html.window.onUnload.listen(onUnloadBrowserListener);
  }

  Future<void> onBeforeUnloadBrowserListener(html.Event event) async {}

  Future<void> onUnloadBrowserListener(html.Event event) async {}

  @override
  void onClose() {
    if (PlatformInfo.isWeb) {
      _onBeforeUnloadBrowserSubscription?.cancel();
      _onUnloadBrowserSubscription?.cancel();
    }
    super.onClose();
  }

  void consumeState(Stream<Either<Failure, Success>> newStateStream) async {
    newStateStream.listen(onData, onError: onError, onDone: onDone);
  }

  void dispatchState(Either<Failure, Success> newState) {
    viewState.value = newState;
  }

  void clearState() {
    viewState.value = Right(UIState.idle);
  }

  void onData(Either<Failure, Success> newState) {
    viewState.value = newState;
    viewState.value.fold(onDataFailureViewState, handleSuccessViewState);
  }

  void onError(dynamic error, StackTrace stackTrace) {
    logWarning('$runtimeType::onError():Error: $error | StackTrace: $stackTrace');
    final isUrgentException = validateUrgentException(error);
    if (isUrgentException) {
      handleUrgentException(exception: error);
    } else {
      handleErrorViewState(error, stackTrace);
    }
  }

  void onDone() {}

  @override
  bool validateUrgentException(dynamic exception) {
    return exception is NoNetworkError
      || exception is BadCredentialsException
      || exception is ConnectionError
      || exception is RefreshTokenFailedException;
  }

  void handleErrorViewState(Object error, StackTrace stackTrace) {}

  @override
  void handleUrgentException({Failure? failure, Exception? exception}) {
    if (PlatformInfo.isWeb) {
      handleUrgentExceptionOnWeb(failure: failure, exception: exception);
    } else if (PlatformInfo.isMobile) {
      handleUrgentExceptionOnMobile(failure: failure, exception: exception);
    } else {
      throw const NoSupportPlatformException();
    }
  }

  void handleUrgentExceptionOnMobile({Failure? failure, Exception? exception}) {
    logWarning('$runtimeType::handleUrgentExceptionOnMobile():Failure: ${failure.runtimeType} | Exception: ${exception.runtimeType}');
    if (exception is ConnectionError) {
      _handleConnectionErrorException();
    } else if (exception is BadCredentialsException) {
      handleBadCredentialsException();
    } else if (exception is RefreshTokenFailedException) {
      handleRefreshTokenFailedException();
    }
  }

  void handleUrgentExceptionOnWeb({Failure? failure, Exception? exception}) {
    logWarning(
      '$runtimeType::handleUrgentExceptionOnWeb(): exception=${exception.runtimeType} | '
      'failure=${failure.runtimeType}',
      webConsoleEnabled: true,
    );
    if (exception is NoNetworkError) {
      _handleNotNetworkErrorException();
    } else if (exception is ConnectionError) {
      _handleConnectionErrorException();
    } else if (exception is BadCredentialsException) {
      handleBadCredentialsException();
    } else if (exception is RefreshTokenFailedException) {
      handleRefreshTokenFailedException();
    } else {
      logWarning(
        '$runtimeType::handleUrgentExceptionOnWeb(): NO branch matched — '
        'will NOT navigate to login. exception=${exception.runtimeType}',
        webConsoleEnabled: true,
      );
    }
  }

  Future<void> _executeBeforeReconnectAndLogOut({required String reason}) async {
    twakeAppManager.setExecutingBeforeReconnect(true);
    await executeBeforeReconnect();
    logError(
      '$runtimeType::_executeBeforeReconnectAndLogOut: '
      'forcing logout after web save-and-reconnect | reason=$reason',
      extras: {'auth_error_type': reason},
      webConsoleEnabled: true,
    );
    keepSignInEmailLinkOfCurrentPage();
    clearDataAndGoToLoginPage();
  }

  void onCancelReconnectWhenSessionExpired() {}

  void _handleConnectionErrorException() {
    if (currentOverlayContext != null && currentContext != null) {
      appToast.showToastErrorMessage(
        currentOverlayContext!,
        AppLocalizations.of(currentContext!).connectionError);
    }
  }

  void showBlockedLinkToast() {
    if (currentOverlayContext == null || currentContext == null) return;
    appToast.showToastErrorMessage(
      currentOverlayContext!,
      AppLocalizations.of(currentContext!).linkCannotBeOpened);
  }

  void _handleNotNetworkErrorException() {
    if (currentOverlayContext != null && currentContext != null) {
      appToast.showToastMessage(
        currentOverlayContext!,
        AppLocalizations.of(currentContext!).no_internet_connection,
        actionName: AppLocalizations.of(currentContext!).skip,
        onActionClick: ToastView.dismiss,
        leadingSVGIcon: imagePaths.icNotConnection,
        backgroundColor: AppColor.textFieldErrorBorderColor,
        textColor: Colors.white,
        infinityToast: true);
    }
  }

  void handleBadCredentialsException() {
    log(
      '$runtimeType::handleBadCredentialsException: hasComposer=${twakeAppManager.hasComposer}',
      webConsoleEnabled: true,
    );
    if (twakeAppManager.hasComposer) {
      _performSaveAndReconnection(reason: 'bad_credentials_401');
    } else {
      _performReconnection(reason: 'bad_credentials_401');
    }
  }

  void _performSaveAndReconnection({required String reason}) {
    if (PlatformInfo.isWeb) {
      log(
        '$runtimeType::_performSaveAndReconnection: web save-and-reconnect path',
        webConsoleEnabled: true,
      );
      _executeBeforeReconnectAndLogOut(reason: reason);
    } else if (PlatformInfo.isMobile) {
      logError(
        '$runtimeType::_performSaveAndReconnection: '
        'forcing logout on mobile after save-and-reconnect | reason=$reason',
        extras: {'auth_error_type': reason},
      );
      clearDataAndGoToLoginPage();
    }
  }

  void _performReconnection({required String reason}) {
    logError(
      '$runtimeType::_performReconnection: '
      'forcing logout | reason=$reason',
      extras: {'auth_error_type': reason},
      webConsoleEnabled: true,
    );
    keepSignInEmailLinkOfCurrentPage();
    clearDataAndGoToLoginPage();
  }

  void handleRefreshTokenFailedException() {
    log(
      '$runtimeType::handleRefreshTokenFailedException: '
      'hasComposer=${twakeAppManager.hasComposer}',
      webConsoleEnabled: true,
    );
    if (twakeAppManager.hasComposer) {
      _performSaveAndReconnection(reason: 'refresh_token_400');
    } else {
      _performReconnection(reason: 'refresh_token_400');
    }
  }

  void onDataFailureViewState(Failure failure) {
    log('$runtimeType::onDataFailureViewState:failure = ${failure.runtimeType}');
    if (failure is FeatureFailure) {
      final isUrgentException = validateUrgentException(failure.exception);
      if (isUrgentException) {
        handleUrgentException(failure: failure, exception: failure.exception);
      } else {
        handleFailureViewState(failure);
      }
    } else {
      handleFailureViewState(failure);
    }
  }

  void handleFailureViewState(Failure failure) async {
    logWarning('$runtimeType::handleFailureViewState():Failure = $failure');
    if (failure is LogoutOidcFailure) {
      await _handleLogoutFcmTeardownAndClearData();
    } else if (failure is GetCompanyServerLoginInfoFailure) {
      handleGetCompanyServerLoginInfoFailure();
    }
  }

  void handleSuccessViewState(Success success) async {
    log('$runtimeType::handleSuccessViewState():Success = ${success.runtimeType}');
    if (success is LogoutOidcSuccess) {
      await _handleLogoutFcmTeardownAndClearData();
    } else if (success is GetCompanyServerLoginInfoSuccess) {
      handleGetCompanyServerLoginInfoSuccess(success.serverLoginInfo);
    }
  }

  void startFpsMeter() {
    FpsManager().start();
    fpsCallback = (fpsInfo) {
      log('$runtimeType::startFpsMeter(): $fpsInfo');
    };
    if (fpsCallback != null) {
      FpsManager().addFpsCallback(fpsCallback!);
    }
  }

  void stopFpsMeter() {
    FpsManager().stop();
    if (fpsCallback != null) {
      FpsManager().removeFpsCallback(fpsCallback!);
    }
  }

  void injectAutoCompleteBindings(Session? session, AccountId? accountId) {
    try {
      ContactAutoCompleteBindings().dependencies();
      requireCapability(session!, accountId!, [tmailContactCapabilityIdentifier]);
      TMailAutoCompleteBindings().dependencies();
    } catch (e) {
      logWarning('$runtimeType::injectAutoCompleteBindings(): exception: $e');
    }
  }

  void injectMdnBindings(Session? session, AccountId? accountId) {
    try {
      requireCapability(session!, accountId!, [CapabilityIdentifier.jmapMdn]);
      MdnInteractorBindings().dependencies();
    } catch(e) {
      logWarning('$runtimeType::injectMdnBindings(): exception: $e');
    }
  }

  void injectForwardBindings(Session? session, AccountId? accountId) {
    try {
      requireCapability(session!, accountId!, [capabilityForward]);
      ForwardingInteractorsBindings().dependencies();
    } catch(e) {
      logWarning('$runtimeType::injectForwardBindings(): exception: $e');
    }
  }

  void injectRuleFilterBindings(Session? session, AccountId? accountId) {
    try {
      requireCapability(session!, accountId!, [capabilityRuleFilter]);
      EmailRulesInteractorBindings().dependencies();
    } catch(e) {
      logWarning('$runtimeType::injectRuleFilterBindings(): exception: $e');
    }
  }

  Future<void> injectFCMBindings(Session? session, AccountId? accountId) async {
    try {
      // FCM is wired through the NumberInbox platform API, which no Stalwart
      // JMAP session ever advertises a Firebase capability for, so the legacy
      // Twake capability gate must not block the setup.
      if (session == null || accountId == null) {
        throw const NotSupportFCMException();
      }
      log('$runtimeType::injectFCMBindings: fcmAvailable = ${AppConfig.fcmAvailable}');
      if (AppConfig.fcmAvailable) {
        await FcmConfiguration.initialize();
        FcmInteractorBindings().dependencies();
        appProviderContainer.read(fcmBindingsRegistrationProvider.notifier).registered();
        FcmService.instance.initialStreamController();
        FcmMessageController.instance.initialize(accountId: accountId, session: session);
        FcmTokenController.instance.initialBindingInteractor();
        await FcmReceiver.instance.onInitialFcmListener();
        if (PlatformInfo.isMobile) {
          await LocalNotificationManager.instance.setUp(groupId: session.username.value);
        }
      } else {
        throw const NotSupportFCMException();
      }
    } catch(e) {
      logWarning('$runtimeType::injectFCMBindings(): exception: $e');
    }
  }

  void injectWebSocket({
    Session? session,
    AccountId? personalAccountId,
    bool isLabelAvailable = false,
  }) {
    try {
      log('$runtimeType::injectWebSocket: isLabelAvailable is $isLabelAvailable');
      if (!session!.canStartWebSocketPush(
        personalAccountId!,
        hasBasicCredentials: authorizationInterceptors.basicAuthorizationHeader != null,
        isWeb: PlatformInfo.isWeb,
      )) {
        throw WebSocketPushNotSupportedException();
      }
      WebSocketInteractorBindings().dependencies();
      WebSocketController.instance.initialize(
        accountId: personalAccountId,
        session: session,
        isLabelAvailable: isLabelAvailable,
      );
    } catch(e) {
      logWarning('$runtimeType::injectWebSocket(): exception: $e');
    }
  }

  AuthenticationType get authenticationType => authorizationInterceptors.authenticationType;

  bool get isAuthenticatedWithOidc => authenticationType == AuthenticationType.oidc;

  bool _isFcmActivated(Session session, AccountId accountId) =>
    AppConfig.fcmAvailable;

  void goToLogin() {
    if (PlatformInfo.isMobile) {
      getCompanyServerLoginInfo(popAllRoute: false);
    } else {
      navigateToLoginPage();
    }
  }

  void removeAllPageAndGoToLogin() {
    if (PlatformInfo.isMobile) {
      getCompanyServerLoginInfo(popAllRoute: true);
    } else {
      navigateToLoginPage();
    }
  }

  /// Redirects to the phone-login welcome route, refusing a replacement when
  /// that route is already visible so GetX cannot dispose the live welcome
  /// controller (TextEditingController used after being disposed).
  void navigateToTwakeWelcomePage({bool popAllRoute = false}) {
    if (Get.currentRoute == AppRoutes.twakeWelcome) {
      log(
        '$runtimeType::navigateToTwakeWelcomePage: SKIPPED — already on welcome route',
        webConsoleEnabled: true,
      );
      return;
    }
    if (popAllRoute) {
      pushAndPopAll(AppRoutes.twakeWelcome);
    } else {
      popAndPush(AppRoutes.twakeWelcome);
    }
  }

  void navigateToLoginPage() {
    if (Get.currentRoute == AppRoutes.login) {
      log(
        '$runtimeType::navigateToLoginPage: SKIPPED — already on login route',
        webConsoleEnabled: true,
      );
      return;
    }
    log(
      '$runtimeType::navigateToLoginPage: navigating to login from '
      'currentRoute=${Get.currentRoute}',
      webConsoleEnabled: true,
    );
    pushAndPopAll(
      AppRoutes.login,
      arguments: LoginArguments(LoginFormType.none));
  }

  void logout(
    BuildContext context,
    Session? session,
    AccountId? accountId,
    String ownEmailAddress,
  ) {
    if (PlatformInfo.isMobile) {
      showLogoutConfirmDialog(
        context: context,
        userAddress: ownEmailAddress,
        onConfirmAction: () => logoutConfirmed(session, accountId),
      );
    } else {
      logoutConfirmed(session, accountId);
    }
  }

  // Web basic auth keeps one login copy per tab; a user sign out must invalidate the others.
  void _revokeOtherTabsOnWebBasicAuth() {
    if (PlatformInfo.isWeb && !isAuthenticatedWithOidc) {
      cachingManager.revokeOtherTabs();
    }
  }

  /// Signs out without asking: the user has already confirmed.
  Future<void> logoutConfirmed(Session? session, AccountId? accountId) async {
    _revokeOtherTabsOnWebBasicAuth();
    // A forced logout keeps the page for the same user, a sign out must not hand it to the next one on this tab.
    discardSignInEmailLink();
    if (session == null || accountId == null) {
      await clearDataAndGoToLoginPage();
      return;
    }

    await discardWebComposersOnLogout(session, accountId);
    await removeDelegatedComposerSnapshotsOnLogout(
      session: session,
      personalAccountId: accountId,
    );

    _isFcmEnabled = _isFcmActivated(session, accountId);
    if (isAuthenticatedWithOidc) {
      consumeState(logoutOidcInteractor.execute());
    } else {
      await _handleLogoutFcmTeardownAndClearData();
    }
  }

  /// Logs out before signing in to another account, then runs exactly one
  /// callback. It completes only once that callback completed, so a caller
  /// can hold a lock across the whole account switch.
  Future<void> logoutToSignInNewAccount({
    required Session session,
    required AccountId accountId,
    required FutureOr<void> Function() onSuccessCallback,
    required FutureOr<void> Function({Object? exception}) onFailureCallback,
  }) async {
    _LogoutToSignInOutcome outcome;
    try {
      _revokeOtherTabsOnWebBasicAuth();
      await removeDelegatedComposerSnapshotsOnLogout(
        session: session,
        personalAccountId: accountId,
      );
      _isFcmEnabled = _isFcmActivated(session, accountId);
      outcome = await _logoutToSignIn();
    } catch (e) {
      logWarning('BaseController::logoutToSignInNewAccount:Exception = $e');
      outcome = _LogoutToSignInOutcome.failed;
    }

    switch (outcome) {
      case _LogoutToSignInOutcome.loggedOut:
        await onSuccessCallback();
      case _LogoutToSignInOutcome.oidcLogoutCancelled:
        await onFailureCallback(exception: UserCancelledLogoutOIDCFlowException());
      case _LogoutToSignInOutcome.failed:
        await onFailureCallback();
    }
  }

  Future<_LogoutToSignInOutcome> _logoutToSignIn() async {
    if (!isAuthenticatedWithOidc) {
      await _handleDeleteFCMAndClearData();
      return _LogoutToSignInOutcome.loggedOut;
    }

    final logoutViewState = await logoutOidcInteractor.execute().last;
    final isLoggedOut = logoutViewState.fold(
      (failure) => false,
      (success) => success is LogoutOidcSuccess,
    );
    final isCancelledByUser = logoutViewState.fold(
      (failure) => failure is LogoutOidcFailure &&
          _validateUserCancelledLogoutOidcFlow(failure.exception),
      (success) => false,
    );
    if (!isLoggedOut && !isCancelledByUser) return _LogoutToSignInOutcome.failed;

    await _handleDeleteFCMAndClearData();
    return isLoggedOut
        ? _LogoutToSignInOutcome.loggedOut
        : _LogoutToSignInOutcome.oidcLogoutCancelled;
  }

  bool _validateUserCancelledLogoutOidcFlow(dynamic exception) {
   return exception is services.PlatformException &&
      exception.code == OIDCConstant.endSessionFailedCode;
  }

  /// Revocation is bounded best effort; local logout must work offline.
  Future<void> _handleDeleteFCMAndClearData() async {
    if (_isFcmEnabled) await _revokeFcmBeforeLogout();
    await clearAllData();
  }

  Future<void> _revokeFcmBeforeLogout() async {
    final cancelToken = CancelToken();
    try {
      await _handleDeleteFCMRegistration(cancelToken)
          .timeout(const Duration(seconds: 5));
    } on TimeoutException {
      logWarning('FCM revocation: logout deadline exceeded');
    } finally {
      cancelToken.cancel('Session ended');
    }
  }

  Future<bool> _handleDeleteFCMRegistration(CancelToken cancelToken) async {
    _getStoredFirebaseRegistrationInteractor =
        getBinding<GetStoredFirebaseRegistrationInteractor>();
    if (_getStoredFirebaseRegistrationInteractor == null) {
      logWarning('BaseController::_handleDeleteFCMRegistration: registration lookup unavailable; continuing local logout');
      return false;
    }

    try {
      final fcmRegistration = await _getStoredFirebaseRegistrationInteractor?.execute().last;

      if (cancelToken.isCancelled) return false;

      // foldSuccess would not await its onSuccess callback, letting
      // clearAllData() race the revocation (which still needs the credentials
      // clearAllData deletes). Await the attempt before clearing credentials,
      // subject to the logout deadline.
      final storedRegistration = fcmRegistration
          ?.foldSuccessWithResult<GetStoredFirebaseRegistrationSuccess>();
      if (storedRegistration is! GetStoredFirebaseRegistrationSuccess) {
        final failure = storedRegistration;
        if (failure is GetStoredFirebaseRegistrationFailure
            && failure.exception is NotFoundFirebaseRegistrationCacheException) {
          logTrace('BaseController::_handleDeleteFCMRegistration: no stored registration, nothing to revoke');
          return true;
        }
        logWarning('BaseController::_handleDeleteFCMRegistration: registration lookup failed; continuing local logout');
        return false;
      }

      _destroyFirebaseRegistrationInteractor = getBinding<RevokePlatformFcmRegistrationInteractor>();
      if (_destroyFirebaseRegistrationInteractor == null) {
        logWarning('BaseController::_handleDeleteFCMRegistration: revocation unavailable; continuing local logout');
        return false;
      }

      final destroyViewState = await _destroyFirebaseRegistrationInteractor!.execute(storedRegistration.firebaseRegistration.id!, cancelToken: cancelToken).last;
      final revoked = destroyViewState.foldSuccessWithResult<DestroyFirebaseRegistrationSuccess>();
      if (revoked is! DestroyFirebaseRegistrationSuccess) {
        logWarning('BaseController::_handleDeleteFCMRegistration: revocation unconfirmed; continuing local logout');
        return false;
      }
      return true;
    } catch (e) {
      logWarning('FCM revocation failed: ${e.runtimeType}');
      return false;
    }
  }

  Future<void> _handleLogoutFcmTeardownAndClearData() async {
    if (_isFcmEnabled) await _revokeFcmBeforeLogout();
    await cachingManager.clearMailDataCached();
    await clearDataAndGoToLoginPage();
  }

  Future<void> executeBeforeReconnect() async {
    final beforeReconnectManager = getBinding<BeforeReconnectManager>();
    await beforeReconnectManager?.executeBeforeReconnectListeners();
  }

  Future<void> clearDataAndGoToLoginPage() async {
    log(
      '$runtimeType::clearDataAndGoToLoginPage: clearing data then routing to login',
      webConsoleEnabled: true,
    );
    await clearAllData();
    log(
      '$runtimeType::clearDataAndGoToLoginPage: data cleared, calling removeAllPageAndGoToLogin',
      webConsoleEnabled: true,
    );
    removeAllPageAndGoToLogin();
  }

  /// Several entry points call this, some without awaiting. Overlapping runs
  /// used to close Hive while another run was still writing to it, so they are
  /// serialised through a single shared future.
  Future<void> clearAllData({BuildContext? context}) =>
      twakeAppManager.runClearDataOnce(() async {
        final delegationContext = context ?? currentContext;
        if (delegationContext != null) {
          try {
            endDelegationSession(delegationContext);
          } catch (error, stackTrace) {
            logError(
              'BaseController::clearAllData: could not end delegation session',
              exception: error,
              stackTrace: stackTrace,
            );
          }
        }
        await clearLocalSessionData();
      });

  int getMinInputLengthAutocomplete({
    required Session session,
    required AccountId accountId,
  }) {
    final minInputLength = session.getMinInputLengthAutocomplete(accountId);
    return minInputLength?.value.toInt() ?? AppConfig.defaultMinInputLengthAutocomplete;
  }

  /// Built when the retry toast shows, which may be long before Retry is tapped.
  VoidCallback retryActionOf(Stream<Either<Failure, Success>> retry) => () => consumeState(retry);

  void showRetryToast(FeatureFailure failure) {
    if (currentOverlayContext == null || currentContext == null) return;

    final exception = failure.exception;
    final errorMessage = exception is MethodLevelErrors && exception.message != null
      ? AppLocalizations.of(currentContext!).unexpectedError(exception.message!)
      : AppLocalizations.of(currentContext!).unknownError;

    appToast.showToastMessageWithMultipleActions(
      currentOverlayContext!,
      errorMessage,
      actions: [
        if (failure.onRetry != null)
          (
            actionName: AppLocalizations.of(currentContext!).retry,
            onActionClick: retryActionOf(failure.onRetry!),
            actionIcon: SvgPicture.asset(imagePaths.icUndo),
          ),
        (
          actionName: AppLocalizations.of(currentContext!).close,
          onActionClick: () => ToastView.dismiss(),
          actionIcon: SvgPicture.asset(
            imagePaths.icClose,
            colorFilter: Colors.white.asFilter(),
          ),
        )
      ],
      backgroundColor: AppColor.toastErrorBackgroundColor,
      textColor: Colors.white,
      infinityToast: true,
    );
  }
}

/// Clears local session data (credentials, caches, auth interceptors).
///
/// Lives outside [BaseController] so flows without a live controller — such
/// as the account-deletion page after its dashboard controller was disposed —
/// can run the exact same teardown, still serialised by callers through
/// [TwakeAppManager.runClearDataOnce].
Future<void> clearLocalSessionData() async {
  getBinding<ActiveAccountWriter>()?.clear();
  await LocalNotificationManager.instance.cancelAll();
  await _clearSentryForSessionEnd();
  final authorizationInterceptors = Get.find<AuthorizationInterceptors>();
  final cachingManager = Get.find<CachingManager>();
  try {
    await Future.wait([
      if (authorizationInterceptors.authenticationType == AuthenticationType.oidc)
        Get.find<DeleteAuthorityOidcInteractor>().execute()
      else
        Get.find<DeleteCredentialInteractor>().execute(),
      cachingManager.clearAll(),
      Get.find<LanguageCacheManager>().removeLanguage(),
    ]);
    authorizationInterceptors.clear();
    Get.find<AuthorizationInterceptors>(tag: BindingTag.isolateTag).clear();
    await cachingManager.closeHive();
  } catch (e) {
    logWarning('clearLocalSessionData: Cannot clear all data: $e');
  } finally {
    AttachmentKeywordConfigManager().clearCache();
  }
}

Future<void> _clearSentryForSessionEnd() async {
  try {
    final sentrySessionCleanup = getBinding<SentrySessionCleanup>();
    if (sentrySessionCleanup == null) {
      SentryManager.instance.clearUser();
      return;
    }
    await sentrySessionCleanup.clearForSessionEnd();
  } catch (e, st) {
    logError(
      'clearLocalSessionData: Cannot clear Sentry session',
      exception: e,
      stackTrace: st,
    );
  }
}
enum _LogoutToSignInOutcome { loggedOut, oidcLogoutCancelled, failed }
