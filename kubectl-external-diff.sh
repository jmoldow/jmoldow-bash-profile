#!/bin/bash
set -x
diff -U3 -N \
  --ignore-matching-lines='^ *      path: .*' \
  --ignore-matching-lines='^ *config.kubernetes.io/path: .*' \
  --ignore-matching-lines='^ *config.kubernetes.io/origin: .*' \
  --ignore-matching-lines='^ *app.kubernetes.io/managed-by: .*' \
  --ignore-matching-lines='^ *kubectl.kubernetes.io/last-applied-configuration: .*' \
  --ignore-matching-lines='^ *notified.notifications.argoproj.io: .*' \
  "$@"
echo $?
set +x
echo
echo
