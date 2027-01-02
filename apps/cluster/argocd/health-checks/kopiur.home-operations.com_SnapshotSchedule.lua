-- Argo CD Lua health check for kopiur.home-operations.com/v1alpha1 SnapshotSchedule.
-- This file is a fragment loaded into the argocd-cm ConfigMap key
-- resource.customizations.health.kopiur.home-operations.com_SnapshotSchedule by the
-- glob loop in templates/argocd-cm.yaml; the filename is the key suffix.
-- Argo CD predefines `hs` and `obj` (the live resource); the chunk must
-- return `hs`. Editors may flag `obj`/`hs` as undefined globals: expected.
hs = {}
obj = obj or {}
spec = obj.spec or {}
schedule = spec.schedule or {}
status = obj.status or {}
lastRun = status.lastCompletedRun or {}
generation = (obj.metadata or {}).generation or 0
observed = status.observedGeneration or 0

if schedule.suspend == true then
  hs.status = "Suspended"
  hs.message = "Snapshot schedule is suspended; no new firings will run."
elseif observed < generation then
  hs.status = "Progressing"
  hs.message = "Waiting for Kopiur to observe the latest schedule specification."
elseif status.lastCompletedRun == nil then
  hs.status = "Progressing"
  hs.message = "No completed run yet."
elseif lastRun.verdict == "Failed" then
  hs.status = "Degraded"
  hs.message = string.format(
    "Last run failed at %s: %d of %d snapshots failed%s",
    tostring(lastRun.at),
    lastRun.failed or 0,
    (lastRun.failed or 0) + (lastRun.succeeded or 0),
    ((lastRun.failedSnapshots or {})[1] ~= nil) and (": " .. table.concat(lastRun.failedSnapshots, ", ")) or ""
  )
else
  hs.status = "Healthy"
  hs.message = "Last run succeeded at " .. tostring(lastRun.completedAt)
end

return hs