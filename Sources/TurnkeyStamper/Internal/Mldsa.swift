import Foundation
import TurnkeyCrypto
import TurnkeyEncoding

enum Mldsa {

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
  ) throws -> MldsaSignature {
    guard let seed = Data(hexString: privateKeyHex) else {
      throw ApiKeyStampError.invalidHexCharacter
    }
    // Data(hexString:) ignores a trailing odd character, so check the string length too.
    guard privateKeyHex.count == MLDSA44.seedSize * 2, seed.count == MLDSA44.seedSize else {
      throw ApiKeyStampError.invalidPrivateKey
    }
    // One C call derives the key, signs, and zeroes the expanded secret key.
    // The signature is discarded below if the derived public key doesn't match.
    guard let result = try? MLDSA44.sign(payload, seed: seed) else {
      throw ApiKeyStampError.signatureFailed
    }
    let derivedPublicKey = result.publicKey.toHexString()
    if derivedPublicKey != publicKeyHex.lowercased() {
      throw ApiKeyStampError.mismatchedPublicKey(expected: publicKeyHex, actual: derivedPublicKey)
    }
    return MldsaSignature(publicKey: result.publicKey, bytes: result.signature)
  }
}
