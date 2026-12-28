import CTurnkeyMLDSA
import Foundation

/// ML-DSA-44 (FIPS 204) backed by the vendored mldsa-native C library.
///
/// Keys are derived from a 32-byte seed, so the same seed always gives the same key pair.
/// Signatures are hedged: each one mixes fresh randomness, so two signatures of the same
/// message differ. Compare public keys in tests, never signature bytes.
enum MLDSA44 {
  static let seedSize = Int(TK_MLDSA44_SEEDBYTES)
  static let publicKeySize = Int(TK_MLDSA44_PUBLICKEYBYTES)
  static let secretKeySize = Int(TK_MLDSA44_SECRETKEYBYTES)
  static let signatureSize = Int(TK_MLDSA44_SIGBYTES)

  enum Error: Swift.Error, Equatable {
    /// An input had the wrong number of bytes.
    case invalidLength(expected: Int, actual: Int)
    /// The C library returned a nonzero result code.
    case failed(code: Int32)
  }

  /// Derives an ML-DSA-44 key pair from a 32-byte seed.
  ///
  /// - Parameter seed: The 32-byte seed. This is the API private key.
  /// - Returns: The 1312-byte public key and the 2560-byte expanded secret key.
  /// - Throws: `MLDSA44.Error` if the seed has the wrong length or key generation fails.
  static func keyPair(seed: Data) throws -> (publicKey: Data, secretKey: Data) {
    try requireLength(seed, seedSize)

    var publicKey = Data(count: publicKeySize)
    var secretKey = Data(count: secretKeySize)
    let rc = publicKey.withUnsafeMutableBytes { pk in
      secretKey.withUnsafeMutableBytes { sk in
        seed.withUnsafeBytes { s in
          tk_mldsa44_keypair_from_seed(
            pk.bindMemory(to: UInt8.self).baseAddress,
            sk.bindMemory(to: UInt8.self).baseAddress,
            s.bindMemory(to: UInt8.self).baseAddress)
        }
      }
    }
    guard rc == 0 else { throw Error.failed(code: rc) }
    return (publicKey, secretKey)
  }

  /// Signs a message with an empty context.
  ///
  /// - Parameters:
  ///   - message: The bytes to sign. For API key stamps, this is the raw request body.
  ///   - secretKey: The 2560-byte secret key from `keyPair(seed:)`.
  /// - Returns: The 2420-byte signature.
  /// - Throws: `MLDSA44.Error` if the key has the wrong length or signing fails.
  static func sign(_ message: Data, secretKey: Data) throws -> Data {
    try requireLength(secretKey, secretKeySize)

    var signature = Data(count: signatureSize)
    let rc = signature.withUnsafeMutableBytes { sig in
      secretKey.withUnsafeBytes { sk in
        message.withUnsafeBytes { m in
          tk_mldsa44_sign(
            sig.bindMemory(to: UInt8.self).baseAddress,
            sk.bindMemory(to: UInt8.self).baseAddress,
            m.bindMemory(to: UInt8.self).baseAddress,
            message.count)
        }
      }
    }
    // On failure the library zeroes the signature buffer; never return it.
    guard rc == 0 else { throw Error.failed(code: rc) }
    return signature
  }

  /// Verifies a signature with an empty context.
  ///
  /// - Returns: `true` only if `signature` is a valid signature over `message` under `publicKey`.
  ///   Wrong-length inputs return `false`.
  static func verify(_ signature: Data, message: Data, publicKey: Data) -> Bool {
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
