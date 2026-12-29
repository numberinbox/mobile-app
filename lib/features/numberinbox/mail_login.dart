import 'package:flutter/foundation.dart';

/// The `Basic` header of the signed-in mailbox, or null when signed out.
///
/// A host app listens to it to sign the user in to, and out of, its other
/// features. It is a credential: never log it.
final ValueNotifier<String?> mailLogin = ValueNotifier(null);
