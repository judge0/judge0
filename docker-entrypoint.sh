#!/usr/bin/env bash
set -euo pipefail

if [[ ${1:-} == */workers || ${1:-} == sleep ]]; then
    # Isolate needs a private cgroup v2 namespace with no processes at its root.
    grep -qx '0::/' /proc/self/cgroup
    sudo mkdir -p /sys/fs/cgroup/worker /run/isolate
    echo "$$" | sudo tee /sys/fs/cgroup/worker/cgroup.procs > /dev/null
    echo '+cpuset +memory' | sudo tee /sys/fs/cgroup/cgroup.subtree_control > /dev/null
    echo /sys/fs/cgroup | sudo tee /run/isolate/cgroup > /dev/null
fi

sudo cron
exec "$@"
