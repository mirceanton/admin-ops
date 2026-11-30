# Registry client credentials

ESO generates one password and bcrypt entry per cluster client. PushSecrets publish
these fields to separate `Zot Registry - <cluster>` items in the `kubernetes-utils`
1Password vault. Zot reads the aggregated bcrypt entries from those items. The
legacy account remains in a separate SOPS-encrypted secret and 1Password item
until all existing clients have migrated.

The generator ExternalSecrets use a zero refresh interval to avoid automatic
password and bcrypt rotation. Preserve their Kubernetes Secrets during cluster
recovery: deleting one causes ESO to generate a new password, and its PushSecret
can replace the corresponding 1Password fields. Rotate deliberately and update
the affected client after the new credential reaches Zot. PushSecret deletion
retains the 1Password item. The 1Password entries are operator-managed and
manual edits can be overwritten by the next push.
