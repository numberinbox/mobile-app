import 'package:model/numberinbox/person_name.dart';
import 'package:flutter/material.dart';
import 'package:jmap_dart_client/jmap/mail/email/email_address.dart';
import 'package:numberinbox_phone/numberinbox_phone.dart' show resolvePhoneNumber;
import 'package:tmail_ui_user/main/localizations/app_localizations.dart';

export 'package:numberinbox_phone/numberinbox_phone.dart'
    show CountryPickerSheet, CountryPickerSheetState, showCountryPicker;

/// Shared country-resolution flow for unresolved phone recipients.
///
/// Shows the country sheet with no preselected country and the raw number
/// plus contact name as a header. Each tapped country is validated with the
/// strict recipient parser: failure keeps the sheet open with a localized
/// inline error and creates nothing; success closes the sheet and returns
/// the resolved recipient with the name retained and a canonical
/// `+E164@numberinbox.com` address. Dismissing the sheet cancels and
/// returns null.
Future<EmailAddress?> resolvePhoneRecipient(
  BuildContext context,
  EmailAddress recipient,
) async {
  final e164 = await resolvePhoneNumber(
    context,
    recipient.email ?? '',
    name: recipient.name,
    errorText: AppLocalizations.of(context).thisEmailAddressInvalid,
  );
  if (e164 == null) return null;
  hostCountryChosen?.call(recipient.email ?? '', e164);
  return EmailAddress(recipient.name, '$e164@numberinbox.com');
}
