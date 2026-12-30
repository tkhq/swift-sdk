/// API key algorithm used by `Stamper`.
///
/// P-256 is the default. ML-DSA-44 signs the raw request body.
public enum ApiKeyAlgorithm: Sendable {
  case p256
  case mlDsa44

  /// Signature scheme used in `X-Stamp` for this algorithm.
  public var scheme: String {
    switch self {
    case .p256:
      return "SIGNATURE_SCHEME_TK_API_P256"
    case .mlDsa44:
      return "SIGNATURE_SCHEME_TK_API_ML_DSA_44"
    }
  }
}
