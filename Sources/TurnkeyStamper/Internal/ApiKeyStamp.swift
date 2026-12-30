import Foundation
import TurnkeyCrypto
import TurnkeyEncoding

/// Builds the `X-Stamp` header value for a request signed with an API key.
///
/// P-256 signatures are ECDSA over the SHA-256 digest of the request body, DER-encoded.
/// ML-DSA-44 signatures are the raw signature over the request body, and the stamp's
/// `publicKey` is the hex SHA-256 of the raw public key.
enum ApiKeyStamp {
  /// The header name for API key stamps.
  static let headerName = "X-Stamp"

  /// Returns the header value: the stamp JSON, base64url-encoded without padding.
  ///
  /// - Throws: `ApiKeyStampError` if the signature or public key has the wrong shape.
  static func value(_ signature: ApiKeySignature) throws -> String {
    try validate(signature)
    let stamp: [String: Any] = [
      "publicKey": signature.stampPublicKey(),
      "scheme": signature.algorithm.scheme,
      "signature": signature.stampSignature(),
    ]
    let jsonData = try JSONSerialization.data(withJSONObject: stamp, options: [])
    return jsonData.base64URLEncodedString()
  }

  private static func validate(_ signature: ApiKeySignature) throws {
    switch signature.algorithm {
    case .p256:
      guard isCompressedP256(signature.publicKeyHex) else {
        throw ApiKeyStampError.invalidPublicKey
      }
      guard !signature.bytes.isEmpty else {
        throw ApiKeyStampError.signatureFailed
      }
    case .mlDsa44:
      guard signature.publicKeyHex.count == MLDSA44.publicKeySize * 2,
        Data(hexString: signature.publicKeyHex)?.count == MLDSA44.publicKeySize
      else {
        throw ApiKeyStampError.invalidPublicKey
      }
      guard signature.bytes.count == MLDSA44.signatureSize else {
        throw ApiKeyStampError.signatureFailed
      }
    }
  }

  /// A compressed P-256 key: 66 hex characters starting with 02 or 03.
  private static func isCompressedP256(_ hex: String) -> Bool {
    guard hex.count == 66, hex.hasPrefix("02") || hex.hasPrefix("03") else { return false }
    return Data(hexString: hex) != nil
  }
}
