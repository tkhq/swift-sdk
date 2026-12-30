import CryptoKit
import Foundation
import TurnkeyEncoding

enum Ecdsa {

  /// Signs the SHA-256 digest of the request body with a P-256 key and returns a stampable signature.
  ///
  /// - Parameters:
  ///   - payload: The raw request body.
  ///   - publicKeyHex: The expected compressed public key in hex. Must match the private key.
  ///   - privateKeyHex: The private key in hex.
  /// - Returns: A DER-encoded ECDSA signature.
  /// - Throws: `ApiKeyStampError` if the key data is invalid, keys don't match, or signing fails.
  static func sign(
    payload: Data,
    publicKeyHex: String,
    privateKeyHex: String
  ) throws -> P256Signature {
    guard let privateKeyData = Data(hexString: privateKeyHex) else {
      throw ApiKeyStampError.invalidHexCharacter
    }
    guard let privateKey = try? P256.Signing.PrivateKey(rawRepresentation: privateKeyData) else {
      throw ApiKeyStampError.invalidPrivateKey
    }
    // we verify that the derived public key matches the expected one
    let derivedPublicKey = privateKey.publicKey.compressedRepresentation.toHexString()
    if derivedPublicKey != publicKeyHex {
      throw ApiKeyStampError.mismatchedPublicKey(expected: publicKeyHex, actual: derivedPublicKey)
    }
    guard let signature = try? privateKey.signature(for: SHA256.hash(data: payload)) else {
      throw ApiKeyStampError.signatureFailed
    }
    return P256Signature(publicKeyHex: publicKeyHex, bytes: signature.derRepresentation)
  }

  /// Signs a SHA-256 digest using a P-256 private key and returns the signature as hex.
  ///
  /// - Parameters:
  ///   - payload: The SHA-256 digest of the request payload to sign.
  ///   - privateKeyHex: The private key in hex format used for signing.
  ///   - format: Signature output format. Defaults to `.der`.
  /// - Returns: ECDSA signature as a hex string in the requested format.
  /// - Throws: `ApiKeyStampError` if the key data is invalid or signing fails.
  static func sign(
    payload: SHA256Digest,
    privateKeyHex: String,
    format: Stamper.SignatureFormat = .der
  ) throws -> String {
    guard let privateKeyData = Data(hexString: privateKeyHex) else {
      throw ApiKeyStampError.invalidHexCharacter
    }
    guard let privateKey = try? P256.Signing.PrivateKey(rawRepresentation: privateKeyData) else {
      throw ApiKeyStampError.invalidPrivateKey
    }
    guard let signature = try? privateKey.signature(for: payload) else {
      throw ApiKeyStampError.signatureFailed
    }
    switch format {
    case .der:
      return signature.derRepresentation.toHexString()
    case .raw:
      return signature.rawRepresentation.toHexString()
    }
  }
}
