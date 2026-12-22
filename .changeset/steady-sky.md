---
bump: major
---

### Public API sync

Sync the generated client and types with the Turnkey API. This release is source-breaking:

- Remove `initFiatOnRamp`, `createFiatOnRampCredential`, and `updateFiatOnRampCredential`, with their request and response types. The API no longer serves them.
- Rename velocity controls to usage controls: the `v1VelocityControl*` types and the `create_velocity_control` and `delete_velocity_controls` activity types are replaced by their `UsageControl` equivalents.
- `getIpAllowlist` now takes a required `allowlistType`; `client.getIpAllowlist()` without arguments no longer compiles.
- `executeSwap` now sends `ACTIVITY_TYPE_EXECUTE_SWAP_V4` (was `ACTIVITY_TYPE_EXECUTE_SWAP_V3`). `TExecuteSwapBody` drops `quoteId`, `minOutputAmount`, and `quotedOutputAmount` in favour of the new bound-quote and market inputs.
- `oauth2Authenticate` now sends `ACTIVITY_TYPE_OAUTH2_AUTHENTICATE_V2` and takes `encryptedMessage` and `targetPublicKey` instead of `authCode`, `codeVerifier`, `redirectUri`, `nonce`, and `bearerTokenTargetPublicKey`. Call the new `initOauth2Authenticate` first.

New cases in public enums, including `v1ApiKeyCurve.api_key_curve_ml_dsa_44`, `v1CredentialType.credential_type_api_key_ml_dsa_44`, and new `v1ActivityType` values. Applications with exhaustive switches over these enums must handle the new cases or add a `default`.
