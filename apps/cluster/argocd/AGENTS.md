# Argo CD Chart Conventions

This chart deploys Argo CD via the upstream `argo-cd` dependency and carries
homelab-specific configuration in local templates.

## Lua Health Checks (`health-checks/`)

Argo CD `resource.customizations.health.*` Lua scripts live in
`health-checks/`, one file per customized resource kind, and are loaded into
the `argocd-cm` ConfigMap by the glob loop in `templates/argocd-cm.yaml`.

- **Filename is the customization key suffix**:
  `health-checks/<group>_<Kind>.lua` becomes
  `resource.customizations.health.<group>_<Kind>` (e.g.
  `kopiur.home-operations.com_SnapshotSchedule.lua` →
  `resource.customizations.health.kopiur.home-operations.com_SnapshotSchedule`).
  Adding a health check is just dropping in a file; no template edits needed.
- **Fragment contract**: each file is a Lua fragment evaluated by Argo CD, not
  a standalone script. Argo CD predefines `obj` (the live resource) and
  collects the return value; every file must build a `hs` table with `status`
  and `message` and end with `return hs`. Valid statuses: `Healthy`,
  `Progressing`, `Degraded`, `Suspended`, `Unknown`.
- Editors may flag `obj`/`hs` as undefined globals; that is expected. Each
  file documents the contract in its header comment — keep those headers when
  editing.
- The directory sits at the chart root (like `dashboards/`) because Helm's
  `.Files` API cannot read from `templates/`.

## Other Local Configuration

- `dashboards/` — Grafana dashboard JSONs, globbed into per-dashboard
  ConfigMaps by `templates/grafana-dashboards-cm.yaml`; filename is the
  dashboard name.
- Non-Lua customizations (jqPath expressions in `ignoreResourceUpdates.*`,
  `resource.exclusions`) stay inline in `templates/argocd-cm.yaml`; only Lua
  health checks are split into files.