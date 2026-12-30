# Vendored: mldsa-native

- Upstream: https://github.com/pq-code-package/mldsa-native
- Version: v2.1.0
- Commit: c9999d77599a9f0f0281ad745ad59a83f177b22c (tags are unsigned; pin by commit)
- License: Apache-2.0 OR ISC OR MIT. Turnkey uses it under Apache-2.0. See mldsa/LICENSE.

## What is copied

- mldsa/mldsa_native.c, mldsa_native.h, mldsa_native_config.h
- mldsa/src/ without src/native/ and src/fips202/native/ (portable C only)
- LICENSE

Files under mldsa/ are unmodified. Turnkey's config and modifications live outside mldsa/.

## Verify

    git clone https://github.com/pq-code-package/mldsa-native /tmp/mldsa-native
    git -C /tmp/mldsa-native checkout c9999d77599a9f0f0281ad745ad59a83f177b22c
    diff -r -x native -x README.md -x mldsa_native_asm.S -x LICENSE /tmp/mldsa-native/mldsa Sources/CTurnkeyMLDSA/mldsa
    cmp /tmp/mldsa-native/LICENSE Sources/CTurnkeyMLDSA/mldsa/LICENSE

Both commands print nothing when the copy matches upstream.

## Updating

Copy the files again from the new upstream commit, review the upstream diff, and update the version and commit above.
