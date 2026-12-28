# Patch, EOL and KEV Risk Ranking — Request Examples

Fake IDs and domains only. Confirm argument names against the discovered
tool schema before calling. Every example below is read-only.

## Discovery

```json
{ "tool": "conduit__search_tools", "arguments": { "query": "patch devices vulnerabilities inventory configurations assets" } }
```

## Datto RMM

Datto list tools default `max` to **50** (API max **250**). Always pass
`max: 250`. When the response includes `pageDetails.nextPageUrl`, extract
**only** the numeric `page` query parameter from that URL and pass it as
`page` on the next `datto_list_sites` / `datto_list_devices` call — never
HTTP-fetch `nextPageUrl` itself. Continue until `nextPageUrl` is null.
One call is never the full site or device set.

```json
{ "tool": "datto_list_sites", "arguments": { "max": 250 } }
```

```json
{
  "tool": "datto_list_sites",
  "arguments": {
    "max": 250,
    "page": 2
  }
}
```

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
still receive a machine record and OS/EOL assessment. Use Conduit
**read**-tier `search_inventory_items` only — never `list_inventory_items`
or `get_inventory_item` (admin-coerced). Supported parameters: `filters`
(JSON **string**), `limit`, `skip`, `fetch_fields`. No `surface`, no
`offset`. Scope endpoints with `category` (`Server`, `Workstation`);
include `s1SiteName` / `s1SiteId` in `filters` (or match those returned
fields) to stay on one site. Default `fetch_fields` `MINIMAL` lacks OS
fields — pass the verified aliases below. Paginate with `skip: 0`, then
`skip += limit`, until a short page or `skip + returned >= totalCount`.

```json
{
  "tool": "search_inventory_items",
  "arguments": {
    "filters": "{\"category\": [\"Server\", \"Workstation\"], \"s1SiteName\": [\"Example Dental Group\"]}",
    "limit": 100,
    "skip": 0,
    "fetch_fields": [
      "id",
      "name",
      "category",
      "resourceType",
      "assetStatus",
      "os",
      "osFamily",
      "osVersion",
      "osNameVersion",
      "hostnames",
      "serialNumber",
      "s1SiteName",
      "s1SiteId",
      "lastActiveDt"
    ]
  }
}
```

```json
{
  "tool": "search_inventory_items",
  "arguments": {
    "filters": "{\"category\": [\"Server\", \"Workstation\"], \"s1SiteName\": [\"Example Dental Group\"]}",
    "limit": 100,
    "skip": 100,
    "fetch_fields": [
      "id",
      "name",
      "category",
      "resourceType",
      "assetStatus",
      "os",
      "osFamily",
      "osVersion",
      "osNameVersion",
      "hostnames",
      "serialNumber",
      "s1SiteName",
      "s1SiteId",
      "lastActiveDt"
    ]
  }
}
```

Cursor-paginate `search_vulnerabilities`: pass `limit` on every call; on
each follow-up pass the `cursor` returned by the previous response; stop
only when a response returns no `cursor`. Refused, early stop, or
page/result cap → mark CVE assessment Incomplete.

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
      { "fieldId": "siteName", "filterType": "EQUALS", "values": ["Example Dental Group"] }
    ],
    "limit": 100,
    "cursor": "eyJvZmZzZXQiOjEwMH0="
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
