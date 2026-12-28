import Foundation
import TurnkeyEncoding

enum MlDsa {

  /// Signs the raw request body with an ML-DSA-44 seed and returns a stampable signature.
  ///
  /// Each signature mixes fresh randomness, so two signatures of the same body differ.
  ///
  /// - Parameters:
  ///   - payload: The raw request body.
  ///   - publicKeyHex: The expected 1312-byte public key in hex. Must match the seed.
  ///   - privateKeyHex: The 32-byte seed in hex.
  /// - Returns: A raw ML-DSA-44 signature.
  /// - Throws: `ApiKeyStampError` if the seed is invalid, keys don't match, or signing fails.
  static func sign(
    payload: Data,
    publicKeyHex: String,
    privateKeyHex: String
  ) throws -> MlDsaSignature {
    guard let seed = Data(hexString: privateKeyHex) else {
      throw ApiKeyStampError.invalidHexCharacter
    }
    // Data(hexString:) ignores a trailing odd character, so check the string length too.
    guard privateKeyHex.count == MLDSA44.seedSize * 2, seed.count == MLDSA44.seedSize else {
      throw ApiKeyStampError.invalidPrivateKey
    }
    guard let keys = try? MLDSA44.keyPair(seed: seed) else {
      throw ApiKeyStampError.invalidPrivateKey
    }
    let derivedPublicKey = keys.publicKey.toHexString()
    if derivedPublicKey != publicKeyHex.lowercased() {
      throw ApiKeyStampError.mismatchedPublicKey(expected: publicKeyHex, actual: derivedPublicKey)
    }
    guard let signature = try? MLDSA44.sign(payload, secretKey: keys.secretKey) else {
      throw ApiKeyStampError.signatureFailed
    }
    return MlDsaSignature(publicKey: keys.publicKey, bytes: signature)
  }
}
