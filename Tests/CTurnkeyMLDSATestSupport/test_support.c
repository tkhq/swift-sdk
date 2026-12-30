/* Test-only: see include/CTurnkeyMLDSATestSupport.h. */
#define __STDC_WANT_LIB_EXT1__ 1
#include <string.h>

#include "mldsa/mldsa_native.h"
#include "CTurnkeyMLDSATestSupport.h"

int tk_test_mldsa44_sign(uint8_t *sig, const uint8_t *seed, const uint8_t *m, size_t mlen,
                         const uint8_t *ctx, size_t ctxlen, const uint8_t *rnd, int externalmu)
{
  uint8_t pk[MLDSA44_PUBLICKEYBYTES];
  uint8_t sk[MLDSA44_SECRETKEYBYTES];
  uint8_t pre[MLD_DOMAIN_SEPARATION_MAX_BYTES];
  size_t prelen = 0;
  int rc;

  if (!externalmu) {
    prelen = turnkey_mldsa44_prepare_domain_separation_prefix(pre, NULL, 0, ctx, ctxlen,
                                                              MLD_PREHASH_NONE);
    if (prelen == 0) {
      return -1;
    }
  }

  rc = turnkey_mldsa44_keypair_internal(pk, sk, seed);
  if (rc == 0) {
    rc = turnkey_mldsa44_signature_internal(sig, m, mlen, pre, prelen, rnd, sk, externalmu);
  }
  (void)memset_s(sk, sizeof(sk), 0, sizeof(sk));
  return rc;
}
