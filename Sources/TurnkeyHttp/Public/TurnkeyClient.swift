import AuthenticationServices
import CryptoKit
import Foundation
import TurnkeyStamper
import TurnkeyTypes

/// Configuration for activity polling
public struct ActivityPollerConfig {
  /// Interval between poll attempts in milliseconds
  public let intervalMs: Int
  /// Maximum number of retry attempts
  public let numRetries: Int

  public init(intervalMs: Int = 1000, numRetries: Int = 3) {
    self.intervalMs = intervalMs
    self.numRetries = numRetries
  }
}

/// Returned when an activity pauses until MFA authenticators approve it.
///
/// The initial request's stamper can query the outstanding requirements. Use the returned
/// fingerprint with an `AttestedStamper` for the second factor's `approveActivity` call.
public struct MfaRequiredError: Error, Sendable {
  public let activity: v1Activity
  /// Best-effort requirements lookup. Empty if unavailable; query `getMfaStatus` to retry.
  public let mfaStatuses: [v1MfaStatus]

  public init(activity: v1Activity, mfaStatuses: [v1MfaStatus]) {
    self.activity = activity
    self.mfaStatuses = mfaStatuses
  }
}

public struct TurnkeyClient {
  public static let baseURLString = "https://api.turnkey.com"
  public static let authProxyBaseURLString = "https://authproxy.turnkey.com"

  // Configuration
  internal let baseUrl: String
  internal let organizationId: String
  internal let authProxyUrl: String?
  internal let authProxyConfigId: String?
  internal let stamper: (any StampProvider)?
  internal let activityPoller: ActivityPollerConfig

  public init(
    organizationId: String,
    baseUrl: String = TurnkeyClient.baseURLString,
    authProxyUrl: String? = nil,
    authProxyConfigId: String? = nil,
    stamper: (any StampProvider)? = nil,
    activityPoller: ActivityPollerConfig = ActivityPollerConfig()
  ) {
    self.organizationId = organizationId
    self.baseUrl = baseUrl
    self.authProxyUrl = authProxyUrl
    self.authProxyConfigId = authProxyConfigId
    self.stamper = stamper
    self.activityPoller = activityPoller
  }

  /// Initializes a `TurnkeyClient` with an API key pair for stamping requests.
  ///
  /// - Parameters:
  ///   - apiPrivateKey: The hex-encoded API private key.
  ///   - apiPublicKey: The hex-encoded API public key.
  ///   - organizationId: The Turnkey organization ID to use as the default for all requests.
  ///   - baseUrl: Optional base URL (defaults to Turnkey production).
  ///   - activityPoller: Optional activity polling configuration.
  ///   - algorithm: The API key's algorithm (defaults to P-256).
  public init(
    apiPrivateKey: String,
    apiPublicKey: String,
    organizationId: String,
    baseUrl: String = TurnkeyClient.baseURLString,
    activityPoller: ActivityPollerConfig = ActivityPollerConfig(),
    algorithm: ApiKeyAlgorithm = .p256
  ) {
    let stamper = Stamper(
      apiPublicKey: apiPublicKey, apiPrivateKey: apiPrivateKey, algorithm: algorithm)
    self.init(
      organizationId: organizationId,
      baseUrl: baseUrl,
      stamper: stamper,
      activityPoller: activityPoller
    )
  }

  /// Initializes a `TurnkeyClient` using an API public key whose private key is stored on-device.
  ///
  /// This selects Secure Enclave if available, otherwise Secure Storage. It validates that the
  /// private key corresponding to `apiPublicKey` is already present in the selected backend.
  ///
  /// - Parameters:
  ///   - apiPublicKey: The hex-encoded API public key (compressed) whose private key is stored on-device.
  ///   - organizationId: The Turnkey organization ID to use as the default for all requests.
  ///   - baseUrl: Optional base URL (defaults to Turnkey production).
  ///   - activityPoller: Optional activity polling configuration.
  public init(
    apiPublicKey: String,
    organizationId: String,
    baseUrl: String = TurnkeyClient.baseURLString,
    activityPoller: ActivityPollerConfig = ActivityPollerConfig()
  ) throws {
    let stamper = try Stamper(apiPublicKey: apiPublicKey)
    self.init(
      organizationId: organizationId,
      baseUrl: baseUrl,
      stamper: stamper,
      activityPoller: activityPoller
    )
  }

  /// Initializes a `TurnkeyClient` with passkey authentication for stamping requests.
  ///
  /// - Parameters:
  ///   - rpId: The Relying Party ID (must match your app's associated domain config).
  ///   - presentationAnchor: The window or view used to present authentication prompts.
  ///   - organizationId: The Turnkey organization ID to use as the default for all requests.
  ///   - baseUrl: Optional base URL (defaults to Turnkey production).
  public init(
    rpId: String,
    presentationAnchor: ASPresentationAnchor,
    organizationId: String,
    baseUrl: String = TurnkeyClient.baseURLString
  ) {
    let stamper = Stamper(rpId: rpId, presentationAnchor: presentationAnchor)
    self.init(
      organizationId: organizationId,
      baseUrl: baseUrl,
      stamper: stamper
    )
  }

  /// Initializes a `TurnkeyClient` with Auth Proxy only.
  ///
  /// - Parameters:
  ///   - authProxyConfigId: The Auth Proxy config ID to include in requests.
  ///   - organizationId: The Turnkey organization ID to use as the default for all requests.
  ///   - authProxyUrl: Optional Auth Proxy URL (defaults to Turnkey production).
  public init(
    authProxyConfigId: String,
    organizationId: String,
    authProxyUrl: String = TurnkeyClient.authProxyBaseURLString
  ) {
    self.init(
      organizationId: organizationId,
      authProxyUrl: authProxyUrl,
      authProxyConfigId: authProxyConfigId,
      stamper: nil
    )
  }

  /// Initializes a `TurnkeyClient` with both API key authentication and Auth Proxy.
  ///
  /// - Parameters:
  ///   - apiPrivateKey: The hex-encoded API private key.
  ///   - apiPublicKey: The hex-encoded API public key.
  ///   - authProxyConfigId: The Auth Proxy config ID to include in requests.
  ///   - organizationId: The Turnkey organization ID to use as the default for all requests.
  ///   - baseUrl: Optional base URL (defaults to Turnkey production).
  ///   - authProxyUrl: Optional Auth Proxy URL (defaults to Turnkey production).
  ///   - algorithm: The API key's algorithm (defaults to P-256).
  public init(
    apiPrivateKey: String,
    apiPublicKey: String,
    authProxyConfigId: String,
    organizationId: String,
    baseUrl: String = TurnkeyClient.baseURLString,
    authProxyUrl: String = TurnkeyClient.authProxyBaseURLString,
    algorithm: ApiKeyAlgorithm = .p256
  ) {
    let stamper = Stamper(
      apiPublicKey: apiPublicKey, apiPrivateKey: apiPrivateKey, algorithm: algorithm)
    self.init(
      organizationId: organizationId,
      baseUrl: baseUrl,
      authProxyUrl: authProxyUrl,
      authProxyConfigId: authProxyConfigId,
      stamper: stamper
    )
  }

  /// Initializes a `TurnkeyClient` with on-device private key (by public key) and Auth Proxy.
  ///
  /// This selects Secure Enclave if available, otherwise Secure Storage. It validates that the
  /// private key corresponding to `apiPublicKey` is already present in the selected backend.
  ///
  /// - Parameters:
  ///   - apiPublicKey: The hex-encoded API public key (compressed) whose private key is stored on-device.
  ///   - authProxyConfigId: The Auth Proxy config ID to include in requests.
  ///   - organizationId: The Turnkey organization ID to use as the default for all requests.
  ///   - baseUrl: Optional base URL (defaults to Turnkey production).
  ///   - authProxyUrl: Optional Auth Proxy URL (defaults to Turnkey production).
  public init(
    apiPublicKey: String,
    authProxyConfigId: String,
    organizationId: String,
    baseUrl: String = TurnkeyClient.baseURLString,
    authProxyUrl: String = TurnkeyClient.authProxyBaseURLString
  ) throws {
    let stamper = try Stamper(apiPublicKey: apiPublicKey)
    self.init(
      organizationId: organizationId,
      baseUrl: baseUrl,
      authProxyUrl: authProxyUrl,
      authProxyConfigId: authProxyConfigId,
      stamper: stamper
    )
  }

  /// Initializes a `TurnkeyClient` with both passkey authentication and Auth Proxy.
  ///
  /// - Parameters:
  ///   - rpId: The Relying Party ID (must match your app's associated domain config).
  ///   - presentationAnchor: The window or view used to present authentication prompts.
  ///   - authProxyConfigId: The Auth Proxy config ID to include in requests.
  ///   - organizationId: The Turnkey organization ID to use as the default for all requests.
  ///   - baseUrl: Optional base URL (defaults to Turnkey production).
  ///   - authProxyUrl: Optional Auth Proxy URL (defaults to Turnkey production).
  public init(
    rpId: String,
    presentationAnchor: ASPresentationAnchor,
    authProxyConfigId: String,
    organizationId: String,
    baseUrl: String = TurnkeyClient.baseURLString,
    authProxyUrl: String = TurnkeyClient.authProxyBaseURLString
  ) {
    let stamper = Stamper(rpId: rpId, presentationAnchor: presentationAnchor)
    self.init(
      organizationId: organizationId,
      baseUrl: baseUrl,
      authProxyUrl: authProxyUrl,
      authProxyConfigId: authProxyConfigId,
      stamper: stamper
    )
  }
}
