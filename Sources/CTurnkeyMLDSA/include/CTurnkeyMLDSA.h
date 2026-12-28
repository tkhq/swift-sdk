/*
 * Turnkey C interface to the vendored mldsa-native library (see ../VENDORED.md).
 * This is the only header Swift sees. All functions return 0 on success and
 * nonzero on failure; callers must check the result.
 */
#ifndef C_TURNKEY_MLDSA_H
#define C_TURNKEY_MLDSA_H

#include <stddef.h>
#include <stdint.h>

#define TK_MLDSA44_PUBLICKEYBYTES 1312
#define TK_MLDSA44_SECRETKEYBYTES 2560
#define TK_MLDSA44_SIGBYTES 2420
#define TK_MLDSA44_SEEDBYTES 32

/* Deterministic key generation from a 32-byte seed (FIPS 204 ML-DSA.KeyGen_internal). */
int tk_mldsa44_keypair_from_seed(uint8_t *pk, uint8_t *sk, const uint8_t *seed);

/* Hedged signing with an empty context. On failure, sig is zeroed. */
int tk_mldsa44_sign(uint8_t *sig, const uint8_t *sk, const uint8_t *m, size_t mlen);

/* Returns 0 only if sig is a valid signature over m under pk (empty context). */
int tk_mldsa44_verify(const uint8_t *sig, const uint8_t *pk, const uint8_t *m, size_t mlen);

#endif /* C_TURNKEY_MLDSA_H */
