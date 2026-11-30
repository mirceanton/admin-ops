# AGENTS.md

## Environment and tooling

Use `mise` for tools. SOPS and age manage secrets; never commit decrypted secrets.

## Repository structure

This repository manages the utils cluster.

- `apps/`: Flux resources and applications.
- `bootstrap/`: Cluster bootstrap Helmfile.
- `components/`: Reusable Kustomize components; check their assumptions before using them.
- `talos/clusters/utils/`: Talos configuration.
- `.scripts/` and `.taskfiles/`: Operational scripts and tasks.

Run `task lint:check` before submitting changes.
