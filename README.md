<div align="center">

# AdminOps

![Talos](https://img.shields.io/badge/talos-linux-FF7000?logo=talos&logoColor=white)
![Flux](https://img.shields.io/badge/flux-v2-5468FF?logo=flux&logoColor=white)
![Renovate](https://img.shields.io/badge/renovate-enabled-1A1F6C?logo=renovatebot&logoColor=white)
![License](https://img.shields.io/github/license/mirceanton/admin-ops)

GitOps repository for my admin cluster: a single-node [Talos Linux](https://www.talos.dev/) cluster, reconciled by [Flux](https://fluxcd.io/), that runs the shared services behind the rest of my homelab.

</div>

## 🎯 Scope

This cluster runs on one ZimaBoard, separately from [home-ops](https://github.com/mirceanton/home-ops) and [public-ops](https://github.com/mirceanton/public-ops). It hosts what those clusters, the network and the CI pipelines rely on.

| Service                                                                                                           | What it does                                                                                      | Address                                                                  |
| ----------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------ |
| [Keycloak](https://www.keycloak.org/)                                                                             | Single sign-on, for the admin tools here and for the home cluster                                 | `auth.admin.mirceanton.com`                                              |
| [1Password Connect](https://developer.1password.com/docs/connect/)                                                | Serves secrets from 1Password to this and other clusters                                          | `op.admin.mirceanton.com`                                                |
| [Zot](https://zotregistry.dev/)                                                                                   | Pull-through cache for public container registries                                                | `registry.admin.mirceanton.com`                                          |
| [Garage](https://garagehq.deuxfleurs.fr/)                                                                         | S3 storage for the backups of the home cluster, on iSCSI volumes from the NAS                     | `garage.admin.mirceanton.com`, `s3.admin.mirceanton.com`                 |
| [Renovate](https://docs.renovatebot.com/)                                                                         | Dependency updates for all my GitHub repositories                                                 | `renovate.admin.mirceanton.com`                                          |
| Konflate                                                                                                          | Previews what a pull request changes in the admin, home and public clusters                       | `konflate.admin.mirceanton.com`                                          |
| [gruntled](https://github.com/mirceanton/gruntled)                                                                | Plans pull requests in my Terragrunt repositories and keeps the full plans private                | `gruntled.admin.mirceanton.com/<repository>`                             |
| [Actions runners](https://github.com/actions/actions-runner-controller)                                           | Self-hosted GitHub Actions runners with access to the internal network                            | –                                                                        |
| [Prometheus](https://prometheus.io/) and [Alertmanager](https://prometheus.io/docs/alerting/latest/alertmanager/) | Metrics for this cluster, the router, the NAS and a Raspberry Pi; alerts go to Hermano            | `prometheus.admin.mirceanton.com`<br>`alertmanager.admin.mirceanton.com` |
| [Hermano](https://github.com/mirceanton/hermano)                                                                  | An AI agent that investigates and fixes alerts, and notifies me through Pushover when it needs me | `hermano.admin.mirceanton.com`                                           |
| [VictoriaLogs](https://docs.victoriametrics.com/victorialogs/)                                                    | Collects syslog from the router and the NAS                                                       | in Grafana                                                               |
| [Grafana](https://grafana.com/)                                                                                   | Dashboards for metrics and logs                                                                   | `grafana.admin.mirceanton.com`                                           |
| [Flux Operator](https://fluxcd.control-plane.io/operator/)                                                        | Web UI for the state of the GitOps deployment                                                     | `flux.admin.mirceanton.com`                                              |

## 📁 Repository Structure

```text
admin-ops/
├── apps/          # Everything Flux deploys, one folder per namespace
├── bootstrap/     # One-time Helmfile that installs Flux, plus early CRDs
├── components/    # Reusable Kustomize components
├── talos/         # Talos machine config (talstomize.yaml + patches/)
├── .renovate/     # Renovate rules
├── .scripts/      # Scripts behind the tasks
└── .taskfiles/    # Task definitions
```

Most apps follow the same layout:

```text
apps/<namespace>/<app>/
├── app.ks.yaml           # Flux Kustomization: what to deploy and what it depends on
├── kustomization.yaml
└── app/                  # The HelmRelease and other manifests
```

To add an app, create that folder and list it in `apps/<namespace>/kustomization.yaml`. Most namespaces deny all traffic by default, so it probably also needs a rule in `apps/<namespace>/network-policies.yaml`.

## ☸️ Platform

| Area           | Components                                                                                                       |
| -------------- | ---------------------------------------------------------------------------------------------------------------- |
| **Networking** | Flannel with enforced NetworkPolicies, MetalLB (layer 2), Envoy Gateway                                          |
| **DNS, TLS**   | external-dns (writes records to the MikroTik router), cert-manager (Let's Encrypt through Cloudflare DNS)        |
| **Secrets**    | External Secrets Operator with 1Password; SOPS and age for the few secrets needed before that works              |
| **Storage**    | OpenEBS ZFS on the node's own disks, iSCSI volumes from the NAS for Garage (democratic-csi), snapshot-controller |
| **Databases**  | CloudNativePG (Postgres for Keycloak, backed up twice a day to S3 storage), Dragonfly (cache for Renovate)       |

Services that other networks use have their own load balancer address, so the firewall can open just that one. The addresses are in [`l2.yaml`](apps/network-system/metallb/config/l2.yaml).

## 🔄 How Changes Are Deployed

```mermaid
flowchart LR
    PR["Pull request"] --> Checks["Lint + Konflate preview"]
    Checks --> Main["Merge to main"]
    Main -->|"checked every 5 minutes"| Flux["Flux"]
    Flux --> Cluster["Admin cluster"]
    OP[("1Password")] -->|"External Secrets"| Cluster
```

Flux deploys only what is in `apps/`. **Talos and Kubernetes are upgraded by hand:** merging a new version in `talos/talstomize.yaml` changes nothing on the node. To see what is still pending there:

```sh
talstomize diff -f talos
```

`talstomize apply -f talos` applies configuration changes. Version upgrades need `talosctl upgrade` or `talosctl upgrade-k8s`.

## 🛠 Working in This Repository

[mise](https://mise.jdx.dev/) installs every tool at the right version:

```sh
mise install
```

| Command             | What it does                                                |
| ------------------- | ----------------------------------------------------------- |
| `task`              | Lists all tasks                                             |
| `task lint`         | Formats all files and checks the workflows                  |
| `task lint:check`   | Checks without changing anything; CI runs this on each push |
| `task sops:decrypt` | Decrypts the SOPS files                                     |
| `task sops:encrypt` | Encrypts them again                                         |

SOPS expects the age key in `age.key` at the root of the repository. That file and decrypted secrets are ignored by git and must never be committed.

## 🚀 Bootstrap

Only needed for a new cluster or a full rebuild. You need the age keys, and the node booted into Talos maintenance mode.

1. **Install Talos.** Apply the machine configuration, then start etcd with `talosctl bootstrap` and fetch the kubeconfig with `talosctl kubeconfig`.

   ```sh
   talstomize apply -f talos -- --insecure
   ```

2. **Add the decryption key.** Create the `flux-system` namespace, and in it a secret named `sops-age` that holds the cluster's age key. Flux needs it to decrypt the secrets in this repository.

3. **Install the early CRDs**, which some apps need before their operator is running.

   ```sh
   helmfile -f bootstrap/crds/helmfile.yaml template -q \
     | yq ea 'select(.kind == "CustomResourceDefinition")' - \
     | kubectl apply --server-side --force-conflicts -f -
   ```

4. **Install Flux.** It then deploys everything in `apps/`.

   ```sh
   helmfile -f bootstrap/helmfile.yaml sync
   ```

## 📜 License

[MIT](LICENSE)
