#!/usr/bin/env bash
# target-bits-check.sh -- fail if src/ calls a builtin whose last bit depends on the target.
#
# f64_exp, f64_exp2, f64_ln, f64_log2 and f64_atan are x87 instructions on x86_64 and software
# elsewhere. Each is within 1 ulp, and they do not always agree, so a sound made with one has
# other last bits on aarch64. An envelope takes garjan_env_exp, and what is worked out once a
# ganita_f64_*_cr (docs/adr/0017-the-same-bits-on-every-target.md). No test can catch a new
# call in general: the two agree on most arguments.
#
# Usage:  ./scripts/target-bits-check.sh
set -euo pipefail

cd "$(dirname "$0")/.."

# Comments may name them; code may not.
FOUND="$(sed 's/#.*//' src/*.cyr | grep -cE '\bf64_(exp2?|ln|log2|atan)\(' || true)"
if [ "$FOUND" -ne 0 ]; then
    grep -nE '^[^#]*\bf64_(exp2?|ln|log2|atan)\(' src/*.cyr
    echo "$FOUND line(s) call a builtin that gives other bits on another target."
    exit 1
fi
echo "no call in src/ depends on the target for its bits"
