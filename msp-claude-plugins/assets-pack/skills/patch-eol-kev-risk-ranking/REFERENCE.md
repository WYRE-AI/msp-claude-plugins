# Patch, EOL and KEV Risk Ranking — Request Examples

Fake IDs and domains only. Confirm argument names against the discovered
tool schema before calling. Every example below is read-only.

## Discovery

```json
{ "tool": "conduit__search_tools", "arguments": { "query": "patch devices vulnerabilities inventory configurations assets" } }
```

## Datto RMM

Datto list tools default `max` to **50** (API max **250**). Always pass
`max: 250` and keep calling while the response `pageDetails.nextPageUrl`
(or the discovered page cursor) is non-null. One call is never the full
site or device set.

```json
{ "tool": "datto_list_sites", "arguments": { "max": 250 } }
```

```json
{
  "tool": "datto_list_sites",
  "arguments": {
    "max": 250,
    "page": "abc123nextpage"
  }
}
```

(`page` comes from the prior response's `pageDetails.nextPageUrl` query
string — confirm the exact argument name against the discovered schema.)

```json
{
  "tool": "datto_list_devices",
  "arguments": {
    "siteUid": "a1b2c3d4-e5f6-7890-abcd-ef1234567890",
    "max": 250
  }
}
```

```json
{ "tool": "datto_get_device", "arguments": { "deviceUid": "d4e5f6a7-b8c9-0d1e-2f3a-4b5c6d7e8f9a" } }
```

```json
{ "tool": "datto_get_site_patches", "arguments": { "siteUid": "a1b2c3d4-e5f6-7890-abcd-ef1234567890" } }
```

```json
{ "tool": "datto_get_device_patches", "arguments": { "deviceUid": "d4e5f6a7-b8c9-0d1e-2f3a-4b5c6d7e8f9a" } }
```

## SuperOps

Advance `page` while `listInfo.hasMore` is true (`hasMore` is `null` on
the last page, never `false`).

```json
{ "tool": "superops_clients_list", "arguments": { "page": 1, "pageSize": 50 } }
```

```json
{ "tool": "superops_assets_list", "arguments": { "clientId": "client-1001", "page": 1, "pageSize": 100 } }
```

```json
{ "tool": "superops_assets_patches", "arguments": { "assetId": "asset-2002", "installationStatus": "NewOrMissing" } }
```

## Kaseya VSA

```json
{ "tool": "kaseya_vsa_list_agents", "arguments": {} }
```

```json
{ "tool": "kaseya_vsa_get_patch_status", "arguments": { "agentId": "345678" } }
```

## SentinelOne (inventory before findings)

Pull endpoint inventory first so agents with zero vulnerability findings
still receive a machine record and OS/EOL assessment. `search_inventory_items`
is Conduit **read** tier; pin `surface` to `ENDPOINT` only (never `IDENTITY`).
Advance `offset` by `limit` until a page returns fewer than `limit` rows.

```json
{
  "tool": "search_inventory_items",
  "arguments": {
    "surface": "ENDPOINT",
    "filters": { "siteName": "Example Dental Group" },
    "limit": 100,
    "offset": 0
  }
}
```

```json
{
  "tool": "search_inventory_items",
  "arguments": {
    "surface": "ENDPOINT",
    "filters": { "siteName": "Example Dental Group" },
    "limit": 100,
    "offset": 100
  }
}
```

```json
{
  "tool": "search_vulnerabilities",
  "arguments": {
    "filters": [
      { "fieldId": "siteName", "filterType": "EQUALS", "values": ["Example Dental Group"] }
    ],
    "limit": 100
  }
}
```

```json
{
  "tool": "search_vulnerabilities",
  "arguments": {
    "filters": [
      { "fieldId": "cveId", "filterType": "EQUALS", "values": ["CVE-2024-0001"] }
    ],
    "limit": 50
  }
}
```

## IT Glue / Hudu (optional criticality)

```json
{ "tool": "itglue__search_configurations", "arguments": { "organization_id": 123456 } }
```

```json
{ "tool": "itglue__get_configuration", "arguments": { "id": 987654 } }
```

```json
{ "tool": "hudu_list_assets", "arguments": { "company_id": 42 } }
```

```json
{ "tool": "hudu_get_asset", "arguments": { "id": 1001 } }
```
