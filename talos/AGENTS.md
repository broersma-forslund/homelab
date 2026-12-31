# Talos Machine Configuration

Workflow for authoring and modifying Talos OS machine configs under `talos/`. The root `AGENTS.md` (default scope, secrets, safety rules) also applies.

## Shell

Always use `pwsh` (PowerShell) to run PowerShell scripts, even if the default shell differs.

## Repository Layout

```
talos/
  nodes/          # Per-node multi-doc YAML patches (node-specific only)
  patches/        # Shared cluster-wide patches
  scripts/        # generate-machineconfig.ps1 — runs talosctl gen config
  devsecrets.yaml # Dev-mode secrets (never commit real secrets)
```

## Validating Configuration

**Always validate using the PowerShell generator script in dev mode. Never run `talosctl apply-config`.**

The script auto-selects the correct patch files and wraps `talosctl gen config` correctly. Dev mode writes output to stdout and requires no live cluster connection:

```pwsh
pwsh talos/scripts/generate-machineconfig.ps1 -NodeName <node> -NodeType <worker|controlplane> -Dev
```

If the script exits 0 and prints valid YAML containing `machine:` and `cluster:` top-level keys, the config is structurally valid. After any change, validate at least one control-plane and one worker node.

## Authoring and Modifying Config

- **Cluster-wide settings** go in `talos/patches/` (e.g. `machine.yaml`, `cluster.yaml`, `feature-gates.yaml`) and apply to all nodes.
- **Node-specific settings** go in `talos/nodes/<node>.yaml` as multi-doc YAML (one or more `---`-separated documents).
- A node file may contain a mix of standard `machine:` / `cluster:` patch fragments **and** named resource documents (`HostnameConfig`, `LinkConfig`, etc.).
- When adding a setting, first check whether it is truly per-node. If it applies to all nodes, put it in `talos/patches/machine.yaml` instead.

## Multi-Document Resource Formats

Talos supports named resource documents alongside traditional `machine:` / `cluster:` patch fragments. Use these in node files for node-specific settings. The set of available resource kinds grows with each Talos release — always consult the upgrade notes for the target version before authoring new documents (see **Migrating from Older Formats** for the URL pattern).

Each named resource document follows this envelope:

```yaml
---
apiVersion: v1alpha1
kind: <ResourceKind>
# resource-specific fields...
```

## Migrating from Older Formats

**Before starting any migration:**

1. Determine the source and target Talos versions from `talos/patches/machine.yaml` (look at `machine.install.image`).
2. Read the Talos upgrade notes for the target version — they list newly introduced resource kinds and deprecated inline fields. The upgrade notes URL follows this pattern (swap the version number as needed):
   `https://docs.siderolabs.com/talos/v1.13/configure-your-talos-cluster/lifecycle-management/upgrading-talos`
   Fetch that page and read the per-version migration sections before making any changes.
3. Run `generate-machineconfig.ps1 -Dev` (see **Validating Configuration**) to capture a baseline before touching any files.

**General migration process:**

1. Identify deprecated or moved fields — the release notes and `talosctl gen config` warnings are the authoritative source for the current version. Do not rely on hardcoded lists.
2. For each deprecated field, find its replacement kind in the docs and convert the inline YAML into a named resource document in the appropriate node file.
3. Fields that are node-specific belong in `talos/nodes/<node>.yaml`. Fields that are cluster-wide belong in `talos/patches/`.
4. Validate after every meaningful change using `generate-machineconfig.ps1 -Dev`.

**Structural rules that apply to every migration:**

- Node-specific settings must live in `talos/nodes/<node>.yaml` as named resource docs or node-scoped `machine:` patch fragments.
- Cluster-wide settings (`machine.install.image`, `machine.kubelet.*`, `machine.sysctls`, `machine.files`, all `cluster:` keys) stay in `talos/patches/` and are never duplicated into node files.
- Preserve per-node `machine:` keys (`nodeLabels`, `certSANs`, node-specific features) as a `machine:` patch fragment at the top of the node file.

## Best-Practices Checklist

When reviewing or auditing config, verify:

- [ ] `machine.install.image` uses a pinned version tag (not `latest`).
- [ ] All node files use multi-doc YAML (`---` separators) with named resource docs for node-specific settings.
- [ ] No duplicate settings between `talos/patches/` and `talos/nodes/` (DRY).
- [ ] No deprecated inline fields remain — check against the target version's release notes.
- [ ] `talos/devsecrets.yaml` is present (needed for `-Dev` validation); real secrets are sealed/encrypted and never committed in plain text.
- [ ] After any change, validate with `generate-machineconfig.ps1 -Dev` for at least one control-plane and one worker node.

## Safety Rules

- **Never** run `talosctl apply-config` or `talosctl upgrade` — only generate and validate config.
- Do not overwrite existing node files without showing a diff and getting confirmation first.
- When making structural changes that affect all nodes (e.g. bumping the installer image), make the change in `talos/patches/machine.yaml`, not in individual node files.