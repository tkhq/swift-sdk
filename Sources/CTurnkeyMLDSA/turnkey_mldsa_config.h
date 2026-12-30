/*
 * Turnkey build configuration for the vendored mldsa-native library (see VENDORED.md).
 * Selected via -DMLD_CONFIG_FILE in Package.swift; replaces mldsa/mldsa_native_config.h.
 * Upstream files under mldsa/ are unmodified.
 */
#ifndef MLD_CONFIG_H
#define MLD_CONFIG_H

/* ML-DSA-44 only. */
#define MLD_CONFIG_PARAMETER_SET 44

/* Public C symbols become turnkey_mldsa44_* so they cannot clash with other copies. */
#define MLD_CONFIG_NAMESPACE_PREFIX turnkey_mldsa44

/* Internal functions are static: only the public API is exported. */
#define MLD_CONFIG_INTERNAL_API_QUALIFIER static

/* Portable C only: MLD_CONFIG_USE_NATIVE_BACKEND_* are deliberately not defined. */

/* Randomness for hedged signing comes from Apple's system CSPRNG. */
#define MLD_CONFIG_CUSTOM_RANDOMBYTES
#if !defined(__ASSEMBLER__)
#include <stddef.h>
#include <stdint.h>
#include <Security/SecRandom.h>
#include "mldsa/src/sys.h"          /* defines MLD_INLINE */
static MLD_INLINE int mld_randombytes(uint8_t *ptr, size_t len)
{
  /* Apple's system CSPRNG; 0 = success, anything else makes signing fail safely */
  return SecRandomCopyBytes(kSecRandomDefault, len, ptr) == errSecSuccess ? 0 : -1;
}
#endif

#endif /* MLD_CONFIG_H */