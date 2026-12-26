/// Credentials read from a QR code — a URL that carries the keys in its query.
///
/// ## Format
/// The QR holds a URL. Only its query parameters matter; scheme, host and path are
/// ignored:
///
/// ```
/// https://<any>?ak=<accessKey>&ck=<campaignKey>&title=<title>&userjwt=<JWT>&st=<streamToken>
/// ```
///
/// | Key | Field |
/// | --- | --- |
/// | `ak` | accessKey |
/// | `ck` | campaignKey |
/// | `title` | label only |
/// | `userjwt` | user JWT (Mission 5) |
/// | `st` | stream token (Mission 9) |
///
/// ## Rules
/// - `ak` and `ck` are read together, or neither: one without the other is rejected,
///   so a half-filled key pair never replaces a working one.
/// - `userjwt` and `st` may come alone.
/// - Blank values count as missing. Values are trimmed.
class QrCredentials {
  const QrCredentials({this.accessKey, this.campaignKey, this.title, this.userJwt, this.streamToken});

  static const String keyAccessKey = 'ak';
  static const String keyCampaignKey = 'ck';
  static const String keyTitle = 'title';
  static const String keyUserJwt = 'userjwt';
  static const String keyStreamToken = 'st';

  final String? accessKey;
  final String? campaignKey;
  final String? title;
  final String? userJwt;
  final String? streamToken;

  bool get hasKeyPair => accessKey != null && campaignKey != null;

  /// Null when the text is not a URL, or carries nothing this demo can use.
  static QrCredentials? parse(String? raw) {
    final text = raw?.trim();
    if (text == null || text.isEmpty) return null;
    final uri = Uri.tryParse(text);
    if (uri == null || !uri.hasQuery) return null;

    final Map<String, String> q;
    try {
      q = uri.queryParameters;
    } on FormatException {
      return null; // malformed percent-encoding
    }
    String? value(String key) {
      final v = q[key]?.trim();
      return (v == null || v.isEmpty) ? null : v;
    }

    final ak = value(keyAccessKey);
    final ck = value(keyCampaignKey);
    final pairOk = ak != null && ck != null;
    final result = QrCredentials(
      accessKey: pairOk ? ak : null,
      campaignKey: pairOk ? ck : null,
      title: value(keyTitle),
      userJwt: value(keyUserJwt),
      streamToken: value(keyStreamToken),
    );
    if (!result.hasKeyPair && result.userJwt == null && result.streamToken == null) return null;
    return result;
  }

  /// The field names that were filled, for the confirmation message.
  List<String> get filledFields => [
    if (accessKey != null) 'accessKey',
    if (campaignKey != null) 'campaignKey',
    if (streamToken != null) 'streamToken',
    if (userJwt != null) 'userJwt',
  ];
}
