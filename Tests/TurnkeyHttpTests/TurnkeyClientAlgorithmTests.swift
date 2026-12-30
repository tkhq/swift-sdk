import Foundation
import Testing
import TurnkeyCrypto
import TurnkeyEncoding
import TurnkeyStamper

@testable import TurnkeyHttp

struct TurnkeyClientAlgorithmTests {

  static func scheme(of client: TurnkeyClient) async throws -> String? {
    let stamper = try #require(client.stamper)
    let (_, value) = try await stamper.stamp(payload: #"{"organizationId":"local"}"#)
    let json = try #require(Data(base64URLEncoded: value))
    let stamp = try #require(try JSONSerialization.jsonObject(with: json) as? [String: String])
    return stamp["scheme"]
  }

  @Test
  func apiKeyClientDefaultsToP256() async throws {
    let pair = TurnkeyCrypto.generateP256KeyPair()
    let client = TurnkeyClient(
      apiPrivateKey: pair.privateKey, apiPublicKey: pair.publicKeyCompressed,
      organizationId: "local")
    #expect(try await Self.scheme(of: client) == "SIGNATURE_SCHEME_TK_API_P256")
  }

  @Test
  func apiKeyClientUsesMlDsa44() async throws {
    let pair = try TurnkeyCrypto.generateMlDsa44KeyPair()
    let client = TurnkeyClient(
      apiPrivateKey: pair.privateKey, apiPublicKey: pair.publicKey,
      organizationId: "local", algorithm: .mlDsa44)
    #expect(try await Self.scheme(of: client) == "SIGNATURE_SCHEME_TK_API_ML_DSA_44")
  }

  @Test
  func authProxyClientUsesMlDsa44() async throws {
    let pair = try TurnkeyCrypto.generateMlDsa44KeyPair()
    let client = TurnkeyClient(
      apiPrivateKey: pair.privateKey, apiPublicKey: pair.publicKey,
      authProxyConfigId: "config", organizationId: "local", algorithm: .mlDsa44)
    #expect(try await Self.scheme(of: client) == "SIGNATURE_SCHEME_TK_API_ML_DSA_44")
  }
}
