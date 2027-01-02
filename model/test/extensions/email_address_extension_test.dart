import 'package:flutter_test/flutter_test.dart';
import 'package:jmap_dart_client/jmap/mail/email/email_address.dart';
import 'package:model/extensions/email_address_extension.dart';
import 'package:model/numberinbox/person_name.dart';

void main() {
  group('EmailAddressExtension::asFullStringWithLtGtCharacter::', () {
    test('Should returns displayName and emailAddress formatted correctly', () {
      final emailAddress = EmailAddress(
        'John Doe',
        'john.doe@example.com',
      );
      expect(
        emailAddress.asFullStringWithLtGtCharacter(),
        'John Doe <john.doe@example.com>',
      );
    });

    test('Should returns displayName as is when emailAddress is empty', () {
      final emailAddress = EmailAddress(
        'jane DOE',
        '',
      );
      expect(emailAddress.asFullStringWithLtGtCharacter(), 'jane DOE');
    });

    test('Should not re-case displayName', () {
      final emailAddress = EmailAddress(
        'Test BTELLIER',
        'btellier@example.com',
      );
      expect(
        emailAddress.asFullStringWithLtGtCharacter(),
        'Test BTELLIER <btellier@example.com>',
      );
    });

    test('Should returns emailAddress enclosed in <> when displayName is empty', () {
      final emailAddress = EmailAddress(
        '',
        'jane.doe@example.com',
      );
      expect(emailAddress.asFullStringWithLtGtCharacter(), '<jane.doe@example.com>');
    });

    test('Should returns an empty string when both displayName and emailAddress are empty', () {
      final emailAddress = EmailAddress('', '');
      expect(emailAddress.asFullStringWithLtGtCharacter(), '');
    });
  });

  group('EmailAddressExtension::asString:: a NumberInbox number', () {
    const number = '+12125550133';
    const address = '$number@numberinbox.com';
    tearDown(() => hostPersonName = null);

    test('Should show the contact name first', () {
      hostPersonName = (asked) => asked == number ? 'Dana' : null;
      expect(EmailAddress('Someone', address).asString(), 'Dana');
    });

    test('Should then show the name the sender gave', () {
      expect(EmailAddress('Someone', address).asString(), 'Someone');
    });

    test('Should then show the number, never the address', () {
      expect(EmailAddress(null, address).asString(), number);
      expect(EmailAddress(address, address).asString(), number);
    });

    test('Should not lend a contact name to a number on another domain', () {
      hostPersonName = (_) => 'Dana';
      addTearDown(() => hostPersonName = null);
      const address = '+12125550134@elsewhere.example';

      expect(EmailAddress(null, address).asString(), address);
    });

    test('Should leave other addresses as they are', () {
      hostPersonName = (_) => 'Dana';
      expect(EmailAddress(null, 'amy@example.com').asString(), 'amy@example.com');
    });
  });
}
