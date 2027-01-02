-- Argo CD Lua health check for tuppr.home-operations.com/v1alpha1 KubernetesUpgrade.
-- This file is a fragment loaded into the argocd-cm ConfigMap key
-- resource.customizations.health.tuppr.home-operations.com_KubernetesUpgrade by the
-- glob loop in templates/argocd-cm.yaml; the filename is the key suffix.
-- Argo CD predefines `hs` and `obj` (the live resource); the chunk must
-- return `hs`. Editors may flag `obj`/`hs` as undefined globals: expected.
hs = {}
status = obj.status or {}
phase = status.phase or ""
message = status.message or ""

if status.observedGeneration ~= nil and obj.metadata.generation ~= nil and status.observedGeneration < obj.metadata.generation then
  hs.status = "Progressing"
  hs.message = "Waiting for Tuppr to observe the latest upgrade specification."
elseif phase == "Completed" then
  hs.status = "Healthy"
  hs.message = message
elseif phase == "Failed" then
  hs.status = "Degraded"
  hs.message = message
elseif phase == "Pending" or phase == "HealthChecking" or phase == "PreHook" or phase == "Draining" or phase == "Upgrading" or phase == "Rebooting" or phase == "PostHook" or phase == "MaintenanceWindow" or phase == "" then
  hs.status = "Progressing"
  hs.message = message
else
  hs.status = "Unknown"
  hs.message = "Unknown Tuppr KubernetesUpgrade phase: " .. phase
end

return hs