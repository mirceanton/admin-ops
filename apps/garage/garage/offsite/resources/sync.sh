#!/bin/sh
# Copies the Garage buckets to Backblaze B2, encrypted. Files that are gone from Garage are hidden in
# Backblaze, which keeps them for another 30 days.
set -eu

# rclone only accepts passwords in its own "obscured" form.
RCLONE_CONFIG_OFFSITE_PASSWORD="$(printf '%s' "${ENCRYPTION_PASSWORD}" | rclone obscure -)"
RCLONE_CONFIG_OFFSITE_PASSWORD2="$(printf '%s' "${ENCRYPTION_SALT}" | rclone obscure -)"
export RCLONE_CONFIG_OFFSITE_PASSWORD RCLONE_CONFIG_OFFSITE_PASSWORD2

for bucket in ${BUCKETS}; do
  # An empty listing would hide the whole offsite copy, so treat it as a fault.
  if [ -z "$(rclone lsf --max-depth 1 "garage:${bucket}")" ]; then
    echo "Garage bucket ${bucket} is empty or missing, not syncing it" >&2
    exit 1
  fi

  echo "Syncing ${bucket}"
  rclone sync "garage:${bucket}" "offsite:${bucket}" "$@"
done
