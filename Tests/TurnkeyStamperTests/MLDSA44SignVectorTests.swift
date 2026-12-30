import CTurnkeyMLDSATestSupport
import Foundation
import Testing
import TurnkeyCrypto

/// Known-answer signing tests from Wycheproof's mldsa_44_sign_seed_test.json
/// (see Fixtures/README.md). Signing in the SDK is hedged, so these call a
/// test-only C helper that takes rnd. rnd is all zeros unless a vector sets it.
struct MLDSA44SignVectorTests {

  struct File: Decodable {
    struct Group: Decodable {
      let privateSeed: String
      let publicKey: String?
      let tests: [Test]
    }
    struct Test: Decodable {
      let tcId: Int
      let comment: String
      let result: String
      let msg: String?
      let mu: String?
      let ctx: String?
      let rnd: String?
      let sig: String
    }
    let testGroups: [Group]
  }

  /// Signs with the test-only helper. Returns nil if the C call fails.
  static func sign(seed: Data, message: Data, context: Data, rnd: Data, externalMu: Bool) -> Data? {
    var sig = Data(count: MLDSA44.signatureSize)
    let rc = sig.withUnsafeMutableBytes { s in
      seed.withUnsafeBytes { sd in
        message.withUnsafeBytes { m in
          context.withUnsafeBytes { c in
            rnd.withUnsafeBytes { r in
              tk_test_mldsa44_sign(
                s.bindMemory(to: UInt8.self).baseAddress,
                sd.bindMemory(to: UInt8.self).baseAddress,
                m.bindMemory(to: UInt8.self).baseAddress, message.count,
                c.bindMemory(to: UInt8.self).baseAddress, context.count,
                r.bindMemory(to: UInt8.self).baseAddress,
                externalMu ? 1 : 0)
            }
          }
        }
      }
    }
    return rc == 0 ? sig : nil
  }

  @Test
  func wycheproofSignSeedVectors() throws {
    let file = try MLDSA44VectorTests.load("mldsa_44_sign_seed_test", as: File.self)
    var checked = 0
    for group in file.testGroups {
      let seed = try MLDSA44VectorTests.hex(group.privateSeed)

      // Wrong-length seeds must be rejected before any signing happens.
      guard seed.count == MLDSA44.seedSize else {
        #expect(throws: MLDSA44.Error.self) { try MLDSA44.publicKey(seed: seed) }
        for t in group.tests {
          #expect(t.result == "invalid", "tcId \(t.tcId)")
          checked += 1
        }
        continue
      }

      if let publicKeyHex = group.publicKey {
        #expect(try MLDSA44.publicKey(seed: seed) == MLDSA44VectorTests.hex(publicKeyHex))
      }

      for t in group.tests {
        let externalMu = t.msg == nil
        let inputHex = try #require(t.msg ?? t.mu, "tcId \(t.tcId) has neither msg nor mu")
        let input = try MLDSA44VectorTests.hex(inputHex)
        let rnd = try t.rnd.map(MLDSA44VectorTests.hex) ?? Data(count: 32)
        let context = try MLDSA44VectorTests.hex(t.ctx ?? "")

        let sig = Self.sign(
          seed: seed, message: input, context: context, rnd: rnd, externalMu: externalMu)
        if t.result == "valid" {
          let expected = try MLDSA44VectorTests.hex(t.sig)
          #expect(sig == expected, "tcId \(t.tcId): \(t.comment)")
        } else {
          #expect(sig == nil, "tcId \(t.tcId): \(t.comment)")
        }
        checked += 1
      }
    }
    #expect(checked == 86)
  }
}
