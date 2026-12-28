/*
 * Turnkey shim over the vendored mldsa-native library (see VENDORED.md).
 * Each function forwards to the library's public API with an empty context.
 * No cryptography is implemented here.
 */
#include "mldsa/mldsa_native.h"
#include "CTurnkeyMLDSA.h"

_Static_assert(TK_MLDSA44_PUBLICKEYBYTES == MLDSA44_PUBLICKEYBYTES, "public key size mismatch");
_Static_assert(TK_MLDSA44_SECRETKEYBYTES == MLDSA44_SECRETKEYBYTES, "secret key size mismatch");
_Static_assert(TK_MLDSA44_SIGBYTES == MLDSA44_BYTES, "signature size mismatch");
_Static_assert(TK_MLDSA44_SEEDBYTES == MLDSA44_SEEDBYTES, "seed size mismatch");

static const uint8_t kEmptyCtx[1] = {0};

/*
 * Library symbols are <MLD_CONFIG_NAMESPACE_PREFIX>_<name>; the prefix is set to
 * turnkey_mldsa44 in turnkey_mldsa_config.h. (mldsa_native.h #undefs its
 * namespace helper after declaring the API, so the names are spelled out here.)
 */

int tk_mldsa44_keypair_from_seed(uint8_t *pk, uint8_t *sk, const uint8_t *seed)
{
  return turnkey_mldsa44_keypair_internal(pk, sk, seed);
}

int tk_mldsa44_sign(uint8_t *sig, const uint8_t *sk, const uint8_t *m, size_t mlen)
{
  return turnkey_mldsa44_signature(sig, m, mlen, kEmptyCtx, 0, sk);
}

int tk_mldsa44_verify(const uint8_t *sig, const uint8_t *pk, const uint8_t *m, size_t mlen)
{
  return turnkey_mldsa44_verify(sig, m, mlen, kEmptyCtx, 0, pk);
}
