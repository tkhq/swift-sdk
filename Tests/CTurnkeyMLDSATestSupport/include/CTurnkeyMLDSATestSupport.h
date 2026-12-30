/*
 * Test-only ML-DSA-44 signing with a caller-supplied rnd, for known-answer
 * tests. Not part of any product; the shipped shim never takes rnd.
 */
#ifndef C_TURNKEY_MLDSA_TEST_SUPPORT_H
#define C_TURNKEY_MLDSA_TEST_SUPPORT_H

#include <stddef.h>
#include <stdint.h>

/*
 * Signs with the key derived from a 32-byte seed. When externalmu is 0, m is
 * the message and ctx/ctxlen form the pure ML-DSA prefix. When externalmu is
 * nonzero, m is a 64-byte mu and ctx is ignored. rnd is 32 bytes.
 * Returns 0 on success; nonzero for a bad context length or signing failure.
 */
int tk_test_mldsa44_sign(uint8_t *sig, const uint8_t *seed, const uint8_t *m, size_t mlen,
                         const uint8_t *ctx, size_t ctxlen, const uint8_t *rnd, int externalmu);

#endif /* C_TURNKEY_MLDSA_TEST_SUPPORT_H */
