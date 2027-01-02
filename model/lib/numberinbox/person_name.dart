/// The name the phone has for a number. The app around Mail gives it; Mail on
/// its own has none.
String? Function(String number)? hostPersonName;

/// Told when a country is chosen for a number [saved] without one.
void Function(String saved, String number)? hostCountryChosen;

/// The domain of a number's address. A test server has another.
const _domain = String.fromEnvironment(
  'NUMBER_MAIL_DOMAIN',
  defaultValue: 'numberinbox.com',
);

final _numberAddress = RegExp(
  '^(\\+\\d+)@${RegExp.escape(_domain)}\$',
  caseSensitive: false,
);

/// The number behind [address], or null when it is not a number's address.
String? numberOfAddress(String? address) =>
    _numberAddress.firstMatch(address ?? '')?.group(1);

/// What to call the person at [address] who calls themselves [ownName]: for a
/// number, the contact's name first. Null when there is no name.
String? personName(String? address, String? ownName) {
  final number = numberOfAddress(address);
  final own = ownName?.trim() ?? '';
  if (number == null) return own.isEmpty ? null : ownName;
  return hostPersonName?.call(number) ??
      (own.isEmpty || own == address || own == number ? null : ownName);
}

/// [address] as it is shown: a number's, without its domain.
String shownAddress(String address) => numberOfAddress(address) ?? address;
