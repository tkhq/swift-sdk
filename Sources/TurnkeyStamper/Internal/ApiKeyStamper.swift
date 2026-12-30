import CryptoKit
import Foundation

enum ApiKeyStamper {

  /// Signs the request body with an API key and returns the base64url-encoded `X-Stamp` value.
  ///
  /// P-256 signs the SHA-256 digest of the body. ML-DSA-44 signs the raw body.
  ///
  /// - Parameters:
  ///   - payload: The raw request body.
  ///   - publicKeyHex: The expected public key in hex. Must match the private key.
  ///   - privateKeyHex: The private key in hex. For ML-DSA-44, this is the 32-byte seed.
  ///   - algorithm: The API key algorithm. Defaults to `.p256`.
  /// - Returns: A base64url-encoded JSON string containing the public key, signature scheme, and signature.
  /// - Throws: `ApiKeyStampError` if the key data is invalid, keys don't match, or signing fails.
  static func stamp(
    payload: Data,
    publicKeyHex: String,
    privateKeyHex: String,
    algorithm: ApiKeyAlgorithm = .p256
  ) throws -> String {
    let signature: ApiKeySignature
    switch algorithm {
    case .p256:
      signature = try Ecdsa.sign(
        payload: payload, publicKeyHex: publicKeyHex, privateKeyHex: privateKeyHex)
    case .mlDsa44:
      signature = try Mldsa.sign(
        payload: payload, publicKeyHex: publicKeyHex, privateKeyHex: privateKeyHex)
    }
    return try ApiKeyStamp.value(signature)
  }

  /// Signs a SHA-256 digest using a P-256 private key and returns the signature as hex.
  ///
  /// Only P-256 is supported; ML-DSA-44 keys can only `stamp`.
  static func sign(
    payload: SHA256Digest,
    privateKeyHex: String,
    format: Stamper.SignatureFormat = .der
  ) throws -> String {
    try Ecdsa.sign(payload: payload, privateKeyHex: privateKeyHex, format: format)
  }
}
