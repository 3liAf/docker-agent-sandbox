#!/usr/bin/env bash
# Verifies, from inside the container, that the isolation flags documented in the
# README are in effect. Exits 1 if any protection is missing.
set -euo pipefail

failures=0

# Usage: report <description> <command...>; the command succeeds if the protection is on
report() {
    local description=$1
    shift
    if "$@"; then
        echo "ok    ${description}"
    else
        echo "FAIL  ${description}" >&2
        failures=$((failures + 1))
    fi
}

status_field() { awk -v key="$1:" '$1 == key { print $2 }' /proc/self/status; }

is_unprivileged() { [ "$(id -u)" -ne 0 ]; }
has_no_capabilities() { [[ "$(status_field CapBnd)" =~ ^0+$ ]]; }
has_no_new_privileges() { [ "$(status_field NoNewPrivs)" = "1" ]; }
has_seccomp_filter() { [ "$(status_field Seccomp)" = "2" ]; }

# Reads the mount flags: a write test would fail for this user even on a writable root
has_read_only_root() {
    awk '$2 == "/" { flags = $4 } END { exit flags !~ /(^|,)ro(,|$)/ }' /proc/mounts
}

# The file holds one header line plus one line per IPv4 route
has_no_network_route() { [ "$(wc -l < /proc/net/route)" -le 1 ]; }

# cgroup v2 only. A missing file counts as "no limit", so the check fails closed
has_cgroup_limit() {
    local limit
    limit=$(cat "/sys/fs/cgroup/$1" 2>/dev/null) || return 1
    [ "${limit%% *}" != "max" ]
}

report "runs as a non-root user (UID $(id -u))" is_unprivileged
report "all capabilities dropped" has_no_capabilities
report "no-new-privileges set" has_no_new_privileges
report "seccomp filter active" has_seccomp_filter
report "root filesystem is read-only" has_read_only_root
report "no network route" has_no_network_route
report "memory limit set" has_cgroup_limit memory.max
report "CPU limit set" has_cgroup_limit cpu.max
report "process limit set" has_cgroup_limit pids.max

if [ "${failures}" -gt 0 ]; then
    echo "${failures} protection(s) missing. See the run command in the README." >&2
    exit 1
fi
echo "All protections are active."
