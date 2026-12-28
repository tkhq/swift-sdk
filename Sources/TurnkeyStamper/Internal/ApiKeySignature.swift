import CryptoKit
import Foundation
import TurnkeyEncoding

/// A signature produced by an API key, plus how it is written into the `X-Stamp` JSON.
protocol ApiKeySignature {
  var algorithm: ApiKeyAlgorithm { get }
  var publicKeyHex: String { get }
  var bytes: Data { get }

  /// The value of the stamp's `publicKey` field.
  func stampPublicKey() -> String

  /// The value of the stamp's `signature` field.
  func stampSignature() -> String
}

/// A DER-encoded ECDSA signature over the SHA-256 digest of the request body.
///
/// The stamp carries the compressed public key and the DER signature, both in hex.
struct P256Signature: ApiKeySignature {
  let publicKeyHex: String
  let bytes: Data

  var algorithm: ApiKeyAlgorithm { .p256 }

  func stampPublicKey() -> String { publicKeyHex }

  func stampSignature() -> String { bytes.toHexString() }
}

/// A raw ML-DSA-44 signature over the request body.
///
/// The stamp carries the hex SHA-256 of the raw public key and the base64url signature.
struct MlDsaSignature: ApiKeySignature {
  let publicKey: Data
  let bytes: Data

  var algorithm: ApiKeyAlgorithm { .mlDsa44 }

  var publicKeyHex: String { publicKey.toHexString() }

  func stampPublicKey() -> String { Data(SHA256.hash(data: publicKey)).toHexString() }

  func stampSignature() -> String { bytes.base64URLEncodedString() }
}
