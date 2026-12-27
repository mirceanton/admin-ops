# Registry cache

Zot runs as a pull-through cache at `https://registry.admin.mirceanton.com`. Upstream mappings are configured in `zot/app/config.yaml`; each upstream has a matching repository prefix, for example `registry.admin.mirceanton.com/ghcr.io/owner/image:tag`.

The configured prefixes are `docker.io`, `registry-1.docker.io`, `ghcr.io`, `gcr.io`, `quay.io`, `registry.k8s.io`, and `oci.external-secrets.io`. Docker Hub aliases use the same upstream. Upstreams are accessed anonymously; private repositories and authenticated Docker Hub pulls require additional credentials. Clients authenticate with the existing home registry credentials and have read-only access. People sign in to the web UI with Keycloak (`admin` realm), also read-only; the static client credentials are checked by Zot itself and keep working when Keycloak is down. The bcrypt password file is stored as a SOPS-encrypted Kubernetes Secret.

The cache uses a 200 GiB ZFS volume. Tagged cache entries not pulled or pushed for 30 days are eligible for removal; untagged manifests are eligible after seven days. The retention schedule is not a hard size-based eviction limit, so monitor volume usage. Digest-only pulls can be fetched again after eviction. A cached tag is rechecked against its upstream after 15 minutes; the first pull of a large image can take longer than a direct pull.

Do not make this single-instance cache the only image source: use registry mirror fallback to the upstream, including for the image used to run Zot itself. The Kubernetes node mirror configuration is managed separately in each cluster's Talos configuration.
