# ML-DSA-44 test vectors

Public test vectors, copied unchanged.

- `ml_dsa_44_nist_vectors.json`: NIST ACVP-Server ML-DSA-sigGen-FIPS204, ML-DSA-sigGen-FIPS204-tr1 and ML-DSA-sigVer-FIPS204 cases, as collected in mono (`src/rust/user/src/fixtures`).
  https://github.com/usnistgov/ACVP-Server/tree/c719d09ba78c58c8a2083f0967c23fafb2e088bc/gen-val/json-files
- `ml_dsa_44_wycheproof_verify.json`: Wycheproof (Apache-2.0), via mono.
  https://github.com/C2SP/wycheproof/blob/20b256949ea8f21a11375619b1825027ca0668bd/testvectors_v1/mldsa_44_verify_test.json
- `mldsa_44_sign_seed_test.json`: Wycheproof (Apache-2.0).
  https://github.com/C2SP/wycheproof/blob/20b256949ea8f21a11375619b1825027ca0668bd/testvectors_v1/mldsa_44_sign_seed_test.json
