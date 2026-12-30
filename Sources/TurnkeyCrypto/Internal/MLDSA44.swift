import CTurnkeyMLDSA
import Foundation

/// ML-DSA-44 (FIPS 204) backed by the vendored mldsa-native C library.
///
/// Keys are derived from a 32-byte seed, so the same seed always gives the same key pair.
/// The expanded secret key never reaches Swift: the C layer derives it from the seed for
/// each call and zeroes it before returning.
/// Signatures are hedged: each one mixes fresh randomness, so two signatures of the same
/// message differ. Compare public keys in tests, never signature bytes.
package enum MLDSA44 {
  package static let seedSize = Int(TK_MLDSA44_SEEDBYTES)
  package static let publicKeySize = Int(TK_MLDSA44_PUBLICKEYBYTES)
  package static let signatureSize = Int(TK_MLDSA44_SIGBYTES)

  package enum Error: Swift.Error, Equatable {
    /// An input had the wrong number of bytes.
    case invalidLength(expected: Int, actual: Int)
    /// The C library returned a nonzero result code.
    case failed(code: Int32)
  }

  /// Derives the ML-DSA-44 public key from a 32-byte seed.
  ///
  /// - Parameter seed: The 32-byte seed. This is the API private key.
  /// - Returns: The 1312-byte public key.
  /// - Throws: `MLDSA44.Error` if the seed has the wrong length or key generation fails.
  package static func publicKey(seed: Data) throws -> Data {
    try requireLength(seed, seedSize)

    var publicKey = Data(count: publicKeySize)
    let rc = publicKey.withUnsafeMutableBytes { pk in
      seed.withUnsafeBytes { s in
        tk_mldsa44_public_key_from_seed(
          pk.bindMemory(to: UInt8.self).baseAddress,
          s.bindMemory(to: UInt8.self).baseAddress)
      }
    }
    guard rc == 0 else { throw Error.failed(code: rc) }
    return publicKey
  }

  /// Signs a message with an empty context, using the key derived from `seed`.
  ///
  /// - Parameters:
  ///   - message: The bytes to sign. For API key stamps, this is the raw request body.
  ///   - seed: The 32-byte seed. This is the API private key.
  /// - Returns: The 1312-byte public key derived from `seed`, so callers can check it,
  ///   and the 2420-byte signature.
  /// - Throws: `MLDSA44.Error` if the seed has the wrong length or signing fails.
  package static func sign(_ message: Data, seed: Data) throws -> (publicKey: Data, signature: Data)
  {
    try requireLength(seed, seedSize)

    var publicKey = Data(count: publicKeySize)
    var signature = Data(count: signatureSize)
    let rc = signature.withUnsafeMutableBytes { sig in
      publicKey.withUnsafeMutableBytes { pk in
        seed.withUnsafeBytes { s in
          message.withUnsafeBytes { m in
            tk_mldsa44_sign_with_seed(
              sig.bindMemory(to: UInt8.self).baseAddress,
              pk.bindMemory(to: UInt8.self).baseAddress,
              s.bindMemory(to: UInt8.self).baseAddress,
              m.bindMemory(to: UInt8.self).baseAddress,
              message.count)
          }
        }
      }
    }
    // On failure the C layer zeroes the signature buffer; never return it.
    guard rc == 0 else { throw Error.failed(code: rc) }
    return (publicKey, signature)
  }

  /// Verifies a signature with an empty context.
  ///
  /// - Returns: `true` only if `signature` is a valid signature over `message` under `publicKey`.
  ///   Wrong-length inputs return `false`.
  package static func verify(_ signature: Data, message: Data, publicKey: Data) -> Bool {
    guard signature.count == signatureSize, publicKey.count == publicKeySize else {
      return false
    }
    let rc = signature.withUnsafeBytes { sig in
      publicKey.withUnsafeBytes { pk in
        message.withUnsafeBytes { m in
          tk_mldsa44_verify(
            sig.bindMemory(to: UInt8.self).baseAddress,
            pk.bindMemory(to: UInt8.self).baseAddress,
            m.bindMemory(to: UInt8.self).baseAddress,
            message.count)
        }
      }
    }
    return rc == 0
  }

  private static func requireLength(_ data: Data, _ expected: Int) throws {
    guard data.count == expected else {
      throw Error.invalidLength(expected: expected, actual: data.count)
    }
  }
}
