import CryptoKit
import Foundation
import Security
import TurnkeyEncoding

public struct TurnkeyCrypto {

  /// Generates a new P-256 keypair and returns it in hex format.
  ///
  /// - Returns: A tuple containing:
  ///   - `publicKeyUncompressed`: The uncompressed public key in hex format.
  ///   - `publicKeyCompressed`: The compressed public key in hex format.
  ///   - `privateKey`: The raw private key in hex format.
  public static func generateP256KeyPair() -> (
    publicKeyUncompressed: String,
    publicKeyCompressed: String,
    privateKey: String
  ) {
    let priv = P256.Signing.PrivateKey()

    let pubHexUncompressed = priv.publicKey.x963Representation.toHexString()
    let pubHexCompressed = priv.publicKey.compressedRepresentation.toHexString()
    let privHex = priv.rawRepresentation.toHexString()

    return (
      publicKeyUncompressed: pubHexUncompressed,
      publicKeyCompressed: pubHexCompressed,
      privateKey: privHex
    )
  }

  /// Generates a new ML-DSA-44 API key pair and returns it in hex format.
  ///
  /// Pass `privateKey` to the stamper as the API private key with `algorithm: .mlDsa44`, and
  /// register `publicKey` with Turnkey as an `API_KEY_CURVE_ML_DSA_44` key.
  ///
  /// - Returns: A tuple containing:
  ///   - `publicKey`: The 1312-byte public key in hex format.
  ///   - `privateKey`: The 32-byte seed in hex format.
  /// - Throws: `CryptoError.invalidPrivateKey` if the system random generator or key derivation fails.
  public static func generateMlDsa44KeyPair() throws -> (publicKey: String, privateKey: String) {
    var seed = Data(count: MLDSA44.seedSize)
    defer { seed.resetBytes(in: 0..<seed.count) }

    let status = seed.withUnsafeMutableBytes { buf in
      SecRandomCopyBytes(kSecRandomDefault, buf.count, buf.baseAddress!)
    }
    guard status == errSecSuccess else {
      throw CryptoError.invalidPrivateKey(NSError(domain: NSOSStatusErrorDomain, code: Int(status)))
    }

    do {
      let publicKey = try MLDSA44.publicKey(seed: seed)
      return (publicKey: publicKey.toHexString(), privateKey: seed.toHexString())
    } catch {
      throw CryptoError.invalidPrivateKey(error)
    }
  }

  /// Derives the compressed public key (hex) from a Secure Enclave `SecKey` private key.
  ///
  /// - Parameter privateKey: A `SecKey` referencing a P-256 private key (e.g., in Secure Enclave).
  /// - Returns: The compressed public key as a hex string.
  /// - Throws: `CryptoError.invalidPublicKey` if the public key cannot be derived or encoded.
  public static func getPublicKey(fromPrivateKey privateKey: SecKey) throws -> String {
    guard let publicKey = SecKeyCopyPublicKey(privateKey) else {
      throw CryptoError.invalidPublicKey
    }
    var externalError: Unmanaged<CFError>?
    guard let pubData = SecKeyCopyExternalRepresentation(publicKey, &externalError) as Data? else {
      throw CryptoError.invalidPublicKey
    }

    let cryptoPublicKey: P256.Signing.PublicKey
    do {
      cryptoPublicKey = try P256.Signing.PublicKey(x963Representation: pubData)
    } catch {
      throw CryptoError.invalidPublicKey
    }

    return cryptoPublicKey.compressedRepresentation.toHexString()
  }

  /// Decrypts a credential bundle using the provided ephemeral private key.
  ///
  /// - Parameters:
  ///   - encryptedBundle: The base58-encoded bundle string.
  ///   - ephemeralPrivateKey: The ephemeral private key used for HPKE decryption.
  /// - Returns: A tuple containing the decrypted signing private key and corresponding public key.
  /// - Throws: `CryptoError` if decryption or decoding fails.
  public static func decryptCredentialBundle(
    encryptedBundle: String,
    ephemeralPrivateKey: P256.KeyAgreement.PrivateKey
  ) throws -> (P256.Signing.PrivateKey, P256.Signing.PublicKey) {
    return try HpkeHelpers.decryptCredentialBundle(
      encryptedBundle: encryptedBundle,
      ephemeralPrivateKey: ephemeralPrivateKey
    )
  }

  /// Decrypts an export bundle and returns either a hex string or mnemonic depending on configuration.
  ///
  /// - Parameters:
  ///   - exportBundle: A signed and encrypted bundle from Turnkey's enclave.
  ///   - organizationId: The expected organization ID to verify against.
  ///   - embeddedPrivateKey: The raw embedded private key in hex format.
  ///   - dangerouslyOverrideSignerPublicKey: Optional override of the signer public key (for dev/test).
  ///   - keyFormat: The output format for Solana or other keys.
  ///   - returnMnemonic: If `true`, returns the plaintext as a UTF-8 encoded mnemonic.
  /// - Returns: The decrypted payload as either a mnemonic or hex string.
  /// - Throws: `CryptoError` if any validation, decoding, or decryption fails.
  public static func decryptExportBundle(
    exportBundle: String,
    organizationId: String,
    embeddedPrivateKey: String,
    dangerouslyOverrideSignerPublicKey: String? = nil,
    keyFormat: KeyFormat = .other,
    returnMnemonic: Bool = false
  ) throws -> String {
    guard let keyData = Data(hexString: embeddedPrivateKey) else {
      throw CryptoError.invalidHexString(embeddedPrivateKey)
    }

    let privateKey: P256.KeyAgreement.PrivateKey
    do {
      privateKey = try P256.KeyAgreement.PrivateKey(rawRepresentation: keyData)
    } catch {
      throw CryptoError.invalidPrivateKey(error)
    }

    return try HpkeHelpers.decryptExportBundle(
      exportBundle: exportBundle,
      organizationId: organizationId,
      embeddedPrivateKey: privateKey,
      dangerouslyOverrideSignerPublicKey: dangerouslyOverrideSignerPublicKey,
      keyFormat: keyFormat,
      returnMnemonic: returnMnemonic
    )
  }

  /// Encrypts an OTP code and public key into a bundle for the OTP V2 verification flow.
  ///
  /// Verifies the enclave signature on the target bundle, extracts the target public key,
  /// then HPKE-encrypts `{ otp_code, public_key }` into a formatted bundle.
  ///
  /// - Parameters:
  ///   - otpCode: The OTP code entered by the user.
  ///   - otpEncryptionTargetBundle: The signed encryption bundle returned from `initOtpV2`.
  ///   - publicKey: The public key to bind to the verification token.
  ///   - dangerouslyOverrideSignerPublicKey: Optional override of the signer public key (for dev/test).
  /// - Returns: The encrypted bundle as a JSON string.
  /// - Throws: `CryptoError` if validation or encryption fails.
  public static func encryptOtpCodeToBundle(
    otpCode: String,
    otpEncryptionTargetBundle: String,
    publicKey: String,
    dangerouslyOverrideSignerPublicKey: String? = nil
  ) throws -> String {
    return try HpkeHelpers.encryptOtpCodeToBundle(
      otpCode: otpCode,
      otpEncryptionTargetBundle: otpEncryptionTargetBundle,
      publicKey: publicKey,
      dangerouslyOverrideSignerPublicKey: dangerouslyOverrideSignerPublicKey
    )
  }

  /// Encrypts a mnemonic into a bundle using the import payload from the enclave.
  ///
  /// - Parameters:
  ///   - mnemonic: The plaintext mnemonic string to encrypt.
  ///   - importBundle: The enclave-generated bundle to use for encryption.
  ///   - userId: The expected user ID to verify against.
  ///   - organizationId: The expected organization ID to verify against.
  ///   - dangerouslyOverrideSignerPublicKey: Optional override of the signer public key (for dev/test).
  /// - Returns: The encrypted bundle as a JSON string.
  /// - Throws: `CryptoError` if validation or encryption fails.
  public static func encryptWalletToBundle(
    mnemonic: String,
    importBundle: String,
    userId: String,
    organizationId: String,
    dangerouslyOverrideSignerPublicKey: String? = nil
  ) throws -> String {
    return try HpkeHelpers.encryptWalletToBundle(
      mnemonic: mnemonic,
      importBundle: importBundle,
      userId: userId,
      organizationId: organizationId,
      dangerouslyOverrideSignerPublicKey: dangerouslyOverrideSignerPublicKey
    )
  }
}
