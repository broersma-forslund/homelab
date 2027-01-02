# Agent Workflow

This repository is Kubernetes and Talos infrastructure for a homelab. Applications are Helm charts deployed through Argo CD; Talos machine configurations are generated from shared and node-specific patches.

## Repository Structure

- `apps/` - Helm charts organized by category:
	- `_base/` - Base Argo CD application template
	- `cluster/` - Core cluster services
	- `connectivity/` - Networking services
	- `devices/` - Hardware device operators
	- `home/` - Home automation services
	- `media/` - Media server stack
	- `monitoring/` - Observability stack
	- `security/` - Security services
	- `storage/` - Storage solutions
	- `test/` - Test applications
- `talos/` - Talos OS configuration (machineconfig workflow in `talos/AGENTS.md`):
	- `nodes/` - Per-node configuration files
	- `patches/` - Common configuration patches
	- `scripts/` - PowerShell automation scripts
- `udm/` - UniFi Dream Machine BGP configuration

## Default Scope

- Work locally in the repository and keep changes narrowly scoped.
- Render, lint, inspect, and validate changes only.
- Never apply Kubernetes or Talos changes, upgrade Talos, sync Argo CD, or access a live cluster unless the human operator explicitly takes over that operation.
- Do not create or modify generated output under `talos/rendered/`.
- Preserve existing user changes and do not rewrite unrelated files.

## Shell Commands and RTK

`rtk` is a CLI proxy that filters and compresses command output, saving 60-90% tokens.

- Both devcontainers auto-rewrite shell commands through rtk (Copilot pre-tool hook, OpenCode global plugin). Only prefix commands manually with `rtk` if a command runs unrewritten.
- Meta commands (use directly): `rtk gain` (savings dashboard), `rtk gain --history`, `rtk discover` (find missed opportunities), `rtk proxy <cmd>` (run raw but tracked).

## GitHub Research (Read-Only)

GitHub access is public and read-only. Never authenticate, never write to GitHub (no API mutations, comments, labels, or pushes), and never use tokens.

When given a GitHub link, fetch content efficiently without a browser:

- Pull request: append `.diff` or `.patch` to the PR URL for the full change; `https://api.github.com/repos/<owner>/<repo>/pulls/<n>` for metadata.
- Issue: `https://api.github.com/repos/<owner>/<repo>/issues/<n>` (add `/comments` for discussion).
- Single file: `https://raw.githubusercontent.com/<owner>/<repo>/<ref>/<path>`.
- Whole repository: `git clone --depth 1 https://github.com/<owner>/<repo>.git` into a temporary directory.
- Unauthenticated REST is rate-limited (~60 requests/hour), so prefer `.diff`, `.patch`, and raw URLs over API calls.

## Helm and Kubernetes

- Keep chart ownership local to the affected application or category. Inspect the nearest `Chart.yaml`, `values.yaml`, templates, and parent category chart before editing.
- Do not assume a chart can render without its dependencies. Run `helm dependency build <chart>` when dependencies are declared and are not already available locally.
- Validate a changed chart with `helm lint <chart>` and `helm template <release> <chart>` using representative values. Keep generated output temporary and do not commit it unless the repository explicitly tracks it.
- For changes to `apps/_base/` or category wiring, render the parent chart and inspect generated Argo `Application` objects, paths, namespaces, sync options, pruning, and self-healing behavior.
- Treat CRD-dependent resources as requiring inspection of the owning chart and dependency versions. Do not claim cluster compatibility from template rendering alone.
- Preserve pinned image, chart, and dependency versions. Avoid introducing `latest` tags or unbounded ranges.
- Namespace is supplied by Argo CD and Helm. Do not add `metadata.namespace` to namespaced resources in application templates unless a resource explicitly targets another namespace.
- Keep templates small and organized by purpose, with one Kubernetes resource type per file. Use subdirectories when they make ownership or purpose clear, and use filenames that describe the resource and its purpose or implementation.

## File-Based Chart Configuration

Many charts keep non-template data in chart-root directories that are loaded into ConfigMaps at render time:

- `dashboards/` - Grafana dashboard JSON, globbed per dashboard by `templates/grafana-dashboards-cm.yaml` (filename is the dashboard name).
- `configuration/` - application configuration loaded via `.Files.Glob ... .AsConfig` (home-assistant, nextcloud).
- Chart-specific directories follow the same pattern, e.g. `apps/cluster/argocd/health-checks/` for Argo CD Lua health checks.

Conventions:

- Data directories live at the chart root, next to `templates/`, because Helm's `.Files` API cannot read from `templates/`.
- Load them with `.Files.Glob` (or `.Files.AsConfig` for whole-directory dumps) in a template, and derive ConfigMap keys/names from filenames (e.g. with `regexReplaceAll`) so filenames are self-documenting.
- Prefer adding data files over editing templates when extending this kind of configuration.
- `.Files.Glob` yields `[]uint8` content; use `toString` (or `.AsConfig`) before piping through string functions like `indent`.

## Secrets

- Never request, inspect, copy, log, or invent real credentials.
- Never use or install `kubeseal`, sealing certificates, kubeconfigs, or other credential-bearing tooling in the agent environment.
- Agents may prepare `SealedSecret` structure, placeholders, and documentation. Final sealing and credential entry are a human-only handoff performed outside the devcontainer.
- `talos/devsecrets.yaml` is synthetic development material only. Never replace it with real secrets.
- Treat plaintext `kind: Secret` resources as intentional exceptions that require human review. Do not convert a placeholder into a real value.
- When a change requires a secret, leave a clear placeholder or documented handoff and report that sealing remains outstanding.

## Validation

Choose the narrowest applicable check and report what was run:

- Helm changes: build dependencies if needed, run `helm lint`, then render with `helm template`.
- Talos changes: use `pwsh talos/scripts/generate-machineconfig.ps1 ... -Dev` for at least one control-plane and one worker configuration.
- Shared Argo or category wiring: render the affected parent chart and inspect application paths, namespaces, sync settings, and prune behavior.
- If a check cannot run because it needs cluster access or credentials, stop at the safe local check and state the limitation.

## High-Risk Areas

Review carefully before changing:

- `apps/_base/templates/` because Argo applications default to automated sync, pruning, and self-healing.
- `talos/patches/` because shared patches affect every node.
- `talos/scripts/` because some scripts document human-operated mutation paths.
- Any file containing `kind: Secret`, sealed values, credentials, or secret references.
