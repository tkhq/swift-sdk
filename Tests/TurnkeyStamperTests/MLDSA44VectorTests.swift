import Foundation
import Testing
import TurnkeyCrypto

@testable import TurnkeyStamper

/// Verifies third-party ML-DSA-44 vectors (copied unchanged from mono's
/// src/rust/user/src/fixtures). Cases with a non-empty context are skipped
/// because MLDSA44.verify always uses an empty context.
struct MLDSA44VectorTests {

  struct NistCase: Decodable {
    let tcId: Int
    let testPassed: Bool
    let pk: String
    let context: String
    let message: String
    let signature: String
  }

  struct WycheproofFile: Decodable {
    struct Group: Decodable {
      let publicKey: String
      let tests: [Test]
    }
    struct Test: Decodable {
      let tcId: Int
      let comment: String
      let result: String
      let msg: String
      let sig: String
      let ctx: String?
    }
    let testGroups: [Group]
  }

  static func load<T: Decodable>(_ name: String, as type: T.Type) throws -> T {
    let url = try #require(
      Bundle.module.url(forResource: name, withExtension: "json", subdirectory: "Fixtures"))
    return try JSONDecoder().decode(type, from: Data(contentsOf: url))
  }

  static func hex(_ s: String) throws -> Data {
    let chars = Array(s.utf8)
    try #require(chars.count % 2 == 0, "odd-length hex")
    var out = Data(capacity: chars.count / 2)
    var i = 0
    while i < chars.count {
      let byte = try #require(UInt8(String(decoding: chars[i..<i + 2], as: UTF8.self), radix: 16))
      out.append(byte)
      i += 2
    }
    return out
  }

  @Test
  func nistVectors() throws {
    let cases = try Self.load("ml_dsa_44_nist_vectors", as: [NistCase].self)
    var checked = 0
    for c in cases where c.context.isEmpty {
      let ok = MLDSA44.verify(
        try Self.hex(c.signature), message: try Self.hex(c.message), publicKey: try Self.hex(c.pk))
      #expect(ok == c.testPassed, "NIST tcId \(c.tcId)")
      checked += 1
    }
    #expect(checked == 8)
  }

  @Test
  func wycheproofVectors() throws {
    let file = try Self.load("ml_dsa_44_wycheproof_verify", as: WycheproofFile.self)
    var checked = 0
    for group in file.testGroups {
      let pk = try Self.hex(group.publicKey)
      for t in group.tests where (t.ctx ?? "").isEmpty {
        let ok = MLDSA44.verify(try Self.hex(t.sig), message: try Self.hex(t.msg), publicKey: pk)
        #expect(ok == (t.result == "valid"), "Wycheproof tcId \(t.tcId): \(t.comment)")
        checked += 1
      }
    }
    #expect(checked == 173)
  }
}
