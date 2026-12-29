import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jmap_dart_client/jmap/core/user_name.dart';
import 'package:model/model.dart';
import 'package:tmail_ui_user/features/login/data/local/account_cache_manager.dart';
import 'package:tmail_ui_user/features/login/data/local/token_oidc_cache_manager.dart';
import 'package:tmail_ui_user/features/login/data/network/authentication_client/authentication_client_base.dart';
import 'package:tmail_ui_user/features/login/data/network/interceptors/authorization_interceptors.dart';
import 'package:tmail_ui_user/features/numberinbox/mail_login.dart';
import 'package:tmail_ui_user/main/utils/ios_sharing_manager.dart';

import '../../fixtures/oidc_fixtures.dart';

class _Client extends Fake implements AuthenticationClientBase {}

class _Tokens extends Fake implements TokenOidcCacheManager {}

class _Accounts extends Fake implements AccountCacheManager {}

class _Sharing extends Fake implements IOSSharingManager {}

void main() {
  late AuthorizationInterceptors interceptors;
  late List<String?> heard;

  void listen() => heard.add(mailLogin.value);

  String basic(String user, String password) =>
      'Basic ${base64Encode(utf8.encode('$user:$password'))}';

  void signIn(String user) =>
      interceptors.setBasicAuthorization(UserName(user), Password('pw'));

  setUp(() {
    mailLogin.value = null;
    heard = [];
    mailLogin.addListener(listen);
    interceptors = AuthorizationInterceptors(
      Dio(),
      _Client(),
      _Tokens(),
      _Accounts(),
      _Sharing(),
    );
  });
  tearDown(() => mailLogin.removeListener(listen));

  test('signing in gives the header the mailbox itself uses', () {
    signIn('+12125550123@numberinbox.com');

    expect(mailLogin.value, basic('+12125550123@numberinbox.com', 'pw'));
    expect(mailLogin.value, interceptors.basicAuthorizationHeader);
  });

  test('a new sign-in replaces it', () {
    signIn('a');
    signIn('b');

    expect(heard, [basic('a', 'pw'), basic('b', 'pw')]);
  });

  test('signing out clears it', () {
    signIn('a');
    interceptors.clear();

    expect(mailLogin.value, isNull);
    expect(heard, [basic('a', 'pw'), null]);
  });

  test('an OIDC sign-in leaves it empty', () {
    signIn('a');
    interceptors.setTokenAndAuthorityOidc(
      newToken: OIDCFixtures.tokenOidcExpiredTime,
      newConfig: OIDCFixtures.oidcConfiguration,
    );

    expect(mailLogin.value, isNull);
  });
}
