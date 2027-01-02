-- Argo CD Lua health check for kopiur.home-operations.com/v1alpha1 Snapshot.
-- This file is a fragment loaded into the argocd-cm ConfigMap key
-- resource.customizations.health.kopiur.home-operations.com_Snapshot by the
-- glob loop in templates/argocd-cm.yaml; the filename is the key suffix.
-- Argo CD predefines `hs` and `obj` (the live resource); the chunk must
-- return `hs`. Editors may flag `obj`/`hs` as undefined globals: expected.
hs = {}
status = obj.status or {}
phase = status.phase or ""
failure = status.failure or {}

if phase == "Succeeded" or phase == "Unchanged" or phase == "Discovered" then
  hs.status = "Healthy"
  hs.message = "Snapshot " .. phase
elseif phase == "Failed" then
  hs.status = "Degraded"
  hs.message = failure.message ~= nil and failure.message or "Snapshot run failed"
elseif phase == "Pending" or phase == "Running" or phase == "Deleting" then
  hs.status = "Progressing"
  hs.message = "Snapshot is " .. phase
else
  hs.status = "Unknown"
  hs.message = "Unknown Snapshot phase: " .. phase
end

return hs