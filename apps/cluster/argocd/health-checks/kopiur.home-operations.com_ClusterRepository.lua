-- Argo CD Lua health check for kopiur.home-operations.com/v1alpha1 ClusterRepository.
-- This file is a fragment loaded into the argocd-cm ConfigMap key
-- resource.customizations.health.kopiur.home-operations.com_ClusterRepository by the
-- glob loop in templates/argocd-cm.yaml; the filename is the key suffix.
-- Argo CD predefines `hs` and `obj` (the live resource); the chunk must
-- return `hs`. Editors may flag `obj`/`hs` as undefined globals: expected.
hs = {}
obj = obj or {}
status = obj.status or {}
phase = status.phase or ""

if obj.spec and obj.spec.suspend == true then
  hs.status = "Suspended"
  hs.message = "ClusterRepository is suspended; no new work will run against it."
elseif phase == "Ready" then
  hs.status = "Healthy"
  hs.message = "ClusterRepository is Ready"
elseif phase == "Degraded" or phase == "Failed" then
  hs.status = "Degraded"
  hs.message = "ClusterRepository is " .. phase
elseif phase == "Pending" or phase == "Initializing" or phase == "" then
  hs.status = "Progressing"
  hs.message = phase ~= "" and ("ClusterRepository is " .. phase) or "Waiting for Kopiur to report a ClusterRepository phase."
else
  hs.status = "Unknown"
  hs.message = "Unknown ClusterRepository phase: " .. phase
end

return hs