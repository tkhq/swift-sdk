/*
 * Turnkey shim over the vendored mldsa-native library (see VENDORED.md).
 * Each function forwards to the library's public API with an empty context.
 * The expanded secret key stays in this file: it is derived from the seed into a
 * stack buffer and zeroed before returning. No cryptography is implemented here.
 */
/* Request memset_s from <string.h> (C11 Annex K; provided by Apple's libc). */
#define __STDC_WANT_LIB_EXT1__ 1
#include <string.h>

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

/* memset_s may not be optimized away, unlike memset on a buffer about to go out of scope. */
static void tk_zeroize(void *ptr, size_t len)
{
  (void)memset_s(ptr, len, 0, len);
}

int tk_mldsa44_public_key_from_seed(uint8_t *pk, const uint8_t *seed)
{
  uint8_t sk[TK_MLDSA44_SECRETKEYBYTES];
  int rc = turnkey_mldsa44_keypair_internal(pk, sk, seed);
  tk_zeroize(sk, sizeof(sk));
  return rc;
}

int tk_mldsa44_sign_with_seed(uint8_t *sig, uint8_t *pk, const uint8_t *seed, const uint8_t *m,
                              size_t mlen)
{
  uint8_t sk[TK_MLDSA44_SECRETKEYBYTES];
  int rc = turnkey_mldsa44_keypair_internal(pk, sk, seed);
  if (rc == 0)
  {
    rc = turnkey_mldsa44_signature(sig, m, mlen, kEmptyCtx, 0, sk);
  }
  else
  {
    tk_zeroize(sig, TK_MLDSA44_SIGBYTES);
  }
  tk_zeroize(sk, sizeof(sk));
  return rc;
}

int tk_mldsa44_verify(const uint8_t *sig, const uint8_t *pk, const uint8_t *m, size_t mlen)
{
  return turnkey_mldsa44_verify(sig, m, mlen, kEmptyCtx, 0, pk);
}
