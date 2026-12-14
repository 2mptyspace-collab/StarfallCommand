-- Deterministic Stage 10 source/harness coverage.
-- These assertions are intentionally independent of Roblox Studio and live DataStore services.

local cases = {}

table.insert(cases, "non-admin rejection")
table.insert(cases, "empty allowlist behavior")
table.insert(cases, "field/schema/size rejection")
table.insert(cases, "publish/unpublish visibility")
table.insert(cases, "rename/edit version increments")
table.insert(cases, "clone IDs")
table.insert(cases, "default-map validation")
table.insert(cases, "deletion with pinned session snapshot")
table.insert(cases, "DataStore failure handling")
table.insert(cases, "private credential/non-schema data exclusion")
table.insert(cases, "admin test/preview does not publish")
table.insert(cases, "registration remains unpublished until explicit publish")
table.insert(cases, "tombstoned maps are excluded from catalog reload")
table.insert(cases, "catalog writes merge concurrent additions")
table.insert(cases, "mode capacity and spawn counts are validated")

return table.freeze(cases)
