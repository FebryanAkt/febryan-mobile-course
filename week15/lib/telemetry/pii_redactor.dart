/// Penyaring data pribadi sebelum log/error dikirim ke layanan monitoring
/// atau dianalisis dengan bantuan AI.
///
/// Redaksi bersifat best-effort: tetap lakukan peninjauan manual sebelum
/// membagikan log ke pihak ketiga.
class PiiRedactor {
  const PiiRedactor._();

  static final List<_RedactionRule> _rules = [
    _RedactionRule(
      RegExp(r'[\w.+-]+@[\w-]+\.[\w.-]+'),
      (_) => '[EMAIL_REDACTED]',
    ),
    _RedactionRule(
      RegExp(r'Bearer\s+[A-Za-z0-9\-._~+/]+=*', caseSensitive: false),
      (_) => 'Bearer [TOKEN_REDACTED]',
    ),
    _RedactionRule(
      RegExp(r'eyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+'),
      (_) => '[JWT_REDACTED]',
    ),
    _RedactionRule(
      RegExp(
        r'(api[_-]?key|token|password|secret)\s*[:=]\s*[^\s,;]+',
        caseSensitive: false,
      ),
      (match) => '${match.group(1)}=[SECRET_REDACTED]',
    ),
    _RedactionRule(
      RegExp(r'https?://[^\s]+', caseSensitive: false),
      (_) => '[URL_REDACTED]',
    ),
    _RedactionRule(
      RegExp(r'\b(?:\d{1,3}\.){3}\d{1,3}\b'),
      (_) => '[IP_REDACTED]',
    ),
    _RedactionRule(
      RegExp(r'(?:\+62|62|0)8[0-9]{7,12}\b'),
      (_) => '[PHONE_REDACTED]',
    ),
    _RedactionRule(
      RegExp(
        r'\b[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-'
        r'[0-9a-fA-F]{4}-[0-9a-fA-F]{12}\b',
      ),
      (_) => '[UUID_REDACTED]',
    ),
    _RedactionRule(RegExp(r'\b[0-9a-fA-F]{32,}\b'), (_) => '[HEX_REDACTED]'),
  ];

  /// Mengembalikan salinan teks dengan pola data sensitif disamarkan.
  static String redact(String input) {
    var output = input;
    for (final rule in _rules) {
      output = output.replaceAllMapped(rule.pattern, rule.replacement);
    }
    return output;
  }

  /// Merapikan pesan error agar aman ditampilkan pada dashboard/debug lokal.
  static String redactError(Object error) => redact(error.toString());
}

class _RedactionRule {
  const _RedactionRule(this.pattern, this.replacement);

  final RegExp pattern;
  final String Function(Match match) replacement;
}
