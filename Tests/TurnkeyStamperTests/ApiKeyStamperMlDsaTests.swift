import CryptoKit
import Foundation
import Testing
import TurnkeyEncoding

@testable import TurnkeyCrypto
@testable import TurnkeyStamper

/// ML-DSA-44 API key stamping.
struct ApiKeyStamperMlDsaTests {

  static let seedHex = MLDSA44Tests.seedHex
  static let publicKeyHex = MLDSA44Tests.publicKeyHex
  static let keyId = "9f107644c1084526af3bc8098680b05499a2325a644e388fb4f970e058d19d46"
  static let body = #"{"organizationId":"local"}"#

  static func mlDsaStamper() -> Stamper {
    Stamper(apiPublicKey: publicKeyHex, apiPrivateKey: seedHex, algorithm: .mlDsa44)
  }

  /// Decodes the base64url X-Stamp value into its JSON fields.
  static func decodeStamp(_ value: String) throws -> [String: String] {
    let json = try #require(Data(base64URLEncoded: value))
    return try #require(try JSONSerialization.jsonObject(with: json) as? [String: String])
  }

  /// Decodes the stamp's base64url `signature` field into raw bytes.
  static func signatureBytes(_ stamp: [String: String]) throws -> Data {
    let encoded = try #require(stamp["signature"])
    return try #require(Data(base64URLEncoded: encoded))
  }

  @Test
  func stampUsesSha256KeyIdForFixedSeed() async throws {
    let (name, value) = try await Self.mlDsaStamper().stamp(payload: Self.body)
    let stamp = try Self.decodeStamp(value)

    #expect(name == "X-Stamp")
    #expect(stamp["publicKey"] == Self.keyId)
    #expect(stamp["scheme"] == "SIGNATURE_SCHEME_TK_API_ML_DSA_44")

    let signature = try Self.signatureBytes(stamp)
    #expect(signature.count == 2420)
    let publicKey = try #require(Data(hexString: Self.publicKeyHex))
    #expect(MLDSA44.verify(signature, message: Data(Self.body.utf8), publicKey: publicKey))
  }

  @Test
  func stampSignsRawBodyNotDigest() async throws {
    let (_, value) = try await Self.mlDsaStamper().stamp(payload: Self.body)
    let stamp = try Self.decodeStamp(value)
    let signature = try Self.signatureBytes(stamp)
    let publicKey = try #require(Data(hexString: Self.publicKeyHex))
    let digest = Data(SHA256.hash(data: Data(Self.body.utf8)))
    #expect(!MLDSA44.verify(signature, message: digest, publicKey: publicKey))
  }

  @Test
  func configInitializerUsesAlgorithm() async throws {
    let cfg = ApiKeyStamperConfig(
      apiPublicKey: Self.publicKeyHex, apiPrivateKey: Self.seedHex, algorithm: .mlDsa44)
    let (_, value) = try await Stamper(config: cfg).stamp(payload: Self.body)
    #expect(try Self.decodeStamp(value)["scheme"] == "SIGNATURE_SCHEME_TK_API_ML_DSA_44")
  }

  @Test
  func uppercasePublicKeyIsAccepted() async throws {
    let stamper = Stamper(
      apiPublicKey: Self.publicKeyHex.uppercased(), apiPrivateKey: Self.seedHex,
      algorithm: .mlDsa44)
    let (_, value) = try await stamper.stamp(payload: Self.body)
    #expect(try Self.decodeStamp(value)["publicKey"] == Self.keyId)
  }

  @Test
  func stampsDifferEachTime() async throws {
    let stamper = Self.mlDsaStamper()
    let (_, a) = try await stamper.stamp(payload: Self.body)
    let (_, b) = try await stamper.stamp(payload: Self.body)
    #expect(try Self.decodeStamp(a)["signature"] != Self.decodeStamp(b)["signature"])
  }

  @Test
  func mismatchedPublicKeyThrows() async throws {
    let other = try MLDSA44.keyPair(seed: Data(repeating: 7, count: 32))
    let stamper = Stamper(
      apiPublicKey: other.publicKey.toHexString(), apiPrivateKey: Self.seedHex,
      algorithm: .mlDsa44)
    await #expect(throws: ApiKeyStampError.self) {
      _ = try await stamper.stamp(payload: Self.body)
    }
  }

  @Test
  func badSeedThrows() async throws {
    let badSeeds = [
      String(Self.seedHex.dropLast(2)),  // 31 bytes
      Self.seedHex + "0",  // odd length
      "zz" + Self.seedHex.dropFirst(2),  // not hex
    ]
    for seed in badSeeds {
      let stamper = Stamper(
        apiPublicKey: Self.publicKeyHex, apiPrivateKey: seed, algorithm: .mlDsa44)
      await #expect(throws: ApiKeyStampError.self) {
        _ = try await stamper.stamp(payload: Self.body)
      }
    }
  }

  @Test
  func signIsRejectedForMlDsa() async throws {
    do {
      _ = try await Self.mlDsaStamper().sign(payload: "hello")
      #expect(Bool(false), "Expected sign() to throw for ML-DSA-44")
    } catch let e as StampError {
      guard case .signNotSupportedForAlgorithm(.mlDsa44) = e else {
        #expect(Bool(false), "Unexpected StampError: \(e)")
        return
      }
    }
  }

  @Test
  func p256RemainsTheDefault() async throws {
    let pair = TurnkeyCrypto.generateP256KeyPair()
    let stamper = Stamper(apiPublicKey: pair.publicKeyCompressed, apiPrivateKey: pair.privateKey)
    let (name, value) = try await stamper.stamp(payload: Self.body)
    let stamp = try Self.decodeStamp(value)
    #expect(name == "X-Stamp")
    #expect(stamp["scheme"] == "SIGNATURE_SCHEME_TK_API_P256")
    #expect(stamp["publicKey"] == pair.publicKeyCompressed)
  }
}
