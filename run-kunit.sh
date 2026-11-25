#!/bin/bash
# SPDX-License-Identifier: GPL-2.0
# Copyright Amazon.com Inc. or its affiliates.
#
# Load a KUnit test module and report its KTAP results in dmesg.
# Must run as root.
# Usage: sudo run-kunit.sh <module.ko> [suite]

set -u

if [ "$(id -u)" != "0" ]; then
	echo "$0: must run as root"
	exit 1
fi

ko="${1:-cpuidle-graviton-kunit.ko}"
suite="${2:-poll_until}"
mod=$(basename "$ko" .ko | tr - _)

if [ ! -f "$ko" ]; then
	echo "$0: $ko does not exist" >&2
	exit 1
fi

# Load kunit module, if not already present.
modprobe kunit 2>/dev/null

# A leftover copy from an earlier run would stop this one from loading.
rmmod "$mod" 2>/dev/null

# Bracket our output so a busy ring buffer cannot confuse the parse.
marker="run-kunit-$$-$(date +%s)"
echo "$marker" | tee /dev/kmsg >/dev/null

# Load and run the test suite.
if ! insmod "$ko"; then
	echo "$0: insmod $ko failed" >&2
	echo "$0: the running kernel needs CONFIG_KUNIT" >&2
	exit 1
fi

# Tests run during module init, so the results are already in the log.
out=$(dmesg | sed -n "/$marker/,\$p" | sed -E 's/^\[[^]]*\] +//')

# Remove the test module.
rmmod "$mod" 2>/dev/null

# Print results.
echo "$out" | grep -E '^ *(#|[0-9]+\.\.|ok |not ok |KTAP)' || true

# "# <suite>: pass:3 fail:0 skip:0 total:3", or "# Totals: ..." as a fallback
totals=$(echo "$out" | grep -oE "pass:[0-9]+ fail:[0-9]+ skip:[0-9]+ total:[0-9]+" | tail -1)

if [ -z "$totals" ]; then
	echo "FAIL $suite - no KUnit results found in dmesg" >&2
	exit 1
fi

fail=$(echo "$totals" | sed -E 's/.*fail:([0-9]+).*/\1/')
total=$(echo "$totals" | sed -E 's/.*total:([0-9]+).*/\1/')

if [ "$fail" -ne 0 ]; then
	echo "FAIL $suite - $totals"
	exit 1
fi

if [ "$total" -eq 0 ]; then
	echo "FAIL $suite - no tests ran"
	exit 1
fi

echo "PASS $suite - $totals"
