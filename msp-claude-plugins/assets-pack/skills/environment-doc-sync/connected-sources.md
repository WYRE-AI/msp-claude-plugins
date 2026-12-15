# Connected sources and gaps

Use only tools `conduit__search_tools` returns. Names below are the shapes
documented in this marketplace's vendor plugins. If a row's write path is
"gap", keep the item in the proposed change set and open a draft ticket;
do not invent a tool.

## RMM (observed devices)

| Connector | Read tools | Notes |
|---|---|---|
| Datto RMM | `datto_list_devices`, `datto_get_device`, `datto_find_device`, `datto_list_sites`, `datto_get_site` | Device inventory, site mapping. `datto_get_device_audit` (hardware, software, serials) is admin-tier; if missing from the tool list, mark audit fields Not assessed |
| NinjaOne | `ninjaone_organizations_list`, `ninjaone_organizations_get`, `ninjaone_organizations_devices`, `ninjaone_devices_list`, `ninjaone_devices_get` | Org-scoped device list. Custom fields via `ninjaone_devices_get_custom_fields` when listed |
| Atera, Syncro, SuperOps, Action1, ImmyBot, Kaseya VSA, ConnectWise Automate | Whatever device list/get tools discovery returns | Do not assume names; record the exact tools used |

## Network / firewall / Wi-Fi (observed)

| Connector | Read tools | Notes |
|---|---|---|
| Auvik | `auvik_tenants_list`, `auvik_devices_list`, `auvik_devices_get`, `auvik_devices_get_details`, `auvik_devices_get_warranty`, `auvik_networks_list` | Network inventory and warranty when present |
| Domotz | `domotz_agents_list`, `domotz_devices_list`, `domotz_devices_get`, `domotz_devices_inventory` | LAN discovery including unmanaged hosts |
| Meraki | `semantic_search`, `execute_api` (Conduit: `meraki__semantic_search`, `meraki__execute_api`) | GET-only. Resolve capabilities such as `getOrganizationDevices`, `getDevice` via `semantic_search`. Never call POST/PUT/DELETE or liveTools. `execute_api` is often admin-tier; if absent, Meraki is Not assessed |

## Identity / M365 (observed)

| Connector | Read tools | Notes |
|---|---|---|
| CIPP | `cipp_list_tenants`, `cipp_get_tenant_details`, `cipp_list_users`, `cipp_list_licenses`, `cipp_list_csp_licenses`, `cipp_list_mfa_users`, `cipp_list_domain_health`, `cipp_list_conditional_access_policies` | Multi-tenant. Prefer for fleet MSP work |
| microsoft-graph | `microsoft_graph_suggest_queries`, then `microsoft_graph_get`; `microsoft_graph_list_properties` for schema | Single-tenant RAG loop. Never invent Graph URLs. Do not call `request_access` unless the user asks |

## Backup (observed)

| Connector | Read tools | Notes |
|---|---|---|
| Cove | `cove_devices_list`, `cove_device_get`, `cove_profiles_list`, `cove_device_statistics_list` | Backup device and profile inventory |
| Datto BCDR | `datto_bcdr_list_devices`, `datto_bcdr_get_device`, `datto_bcdr_list_assets`, `datto_bcdr_list_backups`, `datto_bcdr_list_activity` | Appliance and backup history |
| Datto SaaS Protection | `datto_saas_list_domains`, `datto_saas_list_seats`, `datto_saas_list_applications`, `datto_saas_get_backup_stats` | SaaS seat and domain coverage |
| Axcient | `axcient_list_clients`, `axcient_list_devices`, `axcient_list_devices_by_client`, `axcient_get_device`, `axcient_get_job_history` | Client-scoped devices and job history |
| Acronis | `acronis_search`, `acronis_fetch_tenant`, `acronis_fetch_tenants_batch` | Tenant-oriented; map carefully to the MSP client |

## Documentation systems

### IT Glue (unprefixed tool names)

| Role | Tools | Notes |
|---|---|---|
| Read orgs / configs / docs / flexible assets | `search_organizations`, `get_organization`, `search_configurations`, `get_configuration`, `search_documents`, `get_document`, `list_document_folders`, `list_document_sections`, `list_flexible_asset_types`, `search_flexible_assets`, `itglue_health_check` | Configurations and flexible assets are the main doc records for assets |
| Password metadata only | `search_passwords` | Admin tier. Metadata only. Never call `get_password` |
| Approved document writes | `create_document`, `create_document_section`, `update_document_section`, `publish_document`, `unarchive_document` | After explicit approval |
| Approved archive (documents) | `archive_document` | Soft hide. Prefer over any delete |
| **Gap: configuration create / update / archive** | None exposed in the classified Conduit surface (20 tools) | Propose configuration field creates/updates/archives in the change set and draft a ticket; do not invent `create_configuration`, `update_configuration`, or `archive_configuration` |
| **Gap: flexible asset create / update** | None exposed | Same: propose only |
| **Gap: contacts** | No contact tools | Contact data is not directly readable; treat PSA contacts as Observed and IT Glue contact completeness as Not assessed unless returned inside another record |
| **Gap: locations** | No location tools | Use organization fields only |

Never call `delete_document` or `delete_document_section`.

### Hudu

| Role | Tools | Notes |
|---|---|---|
| Read | `hudu_list_companies`, `hudu_get_company`, `hudu_list_assets`, `hudu_get_asset`, `hudu_list_asset_layouts`, `hudu_get_asset_layout`, `hudu_list_articles`, `hudu_get_article`, `hudu_list_websites`, `hudu_get_website`, `hudu_list_folders`, `hudu_list_relations`, `hudu_list_activity_logs` | Primary asset and article reads |
| Password metadata | `hudu_list_asset_passwords` | Admin tier. Never call `hudu_get_asset_password` |
| Approved writes | `hudu_create_asset`, `hudu_update_asset`, `hudu_create_article`, `hudu_update_article`, `hudu_create_company`, `hudu_update_company`, `hudu_create_website`, `hudu_update_website` | After approval, one platform at a time |
| Approved archive | `hudu_archive_asset`, `hudu_archive_article`, `hudu_archive_company` | Prefer archive. Never call `hudu_delete_asset`, `hudu_delete_article`, `hudu_delete_website`, `hudu_delete_company`, or `hudu_delete_asset_password` |

Do not call `hudu_update_asset_layout` from this skill (schema blast radius).

## PSA as documentation system (when that is the CI store)

| Connector | Read (docs / contacts / sites) | Write path for CI updates | Notes |
|---|---|---|---|
| Autotask | `autotask_search_companies`, `autotask_search_contacts`, `autotask_search_configuration_items`, `autotask_get_company_site_configuration` | **Gap:** no configuration-item create/update tool in the classified surface | Propose CI field updates; draft tickets. Ticket create after approval: `autotask_create_ticket` (duplicate search first) |
| ConnectWise Manage | `cw_search_companies`, `cw_get_company`, `cw_search_contacts`, `cw_get_contact`, `cw_search_configurations`, `cw_get_configuration` | **Gap:** no configuration create/update tool | Propose only. Tickets: `cw_create_ticket` after approval |
| HaloPSA | `halopsa_clients_list`, `halopsa_clients_get`, `halopsa_clients_search`, `halopsa_assets_list`, `halopsa_assets_get`, `halopsa_assets_search`, `halopsa_assets_list_types` | **Gap:** no asset create/update tool; write surface is tickets/clients only | Propose asset field updates; draft tickets via `halopsa_tickets_create` after approval. **Gap:** no dedicated sites list/get tool in the classified read set; site placement on assets is Not assessed unless the asset payload includes it |

## Optional enrichment (never required)

| Connector | Read tools | Use |
|---|---|---|
| Liongard | `liongard_environments_list`, `liongard_systems_list`, `liongard_inventory_devices`, `liongard_inventory_device_get` | Extra Observed evidence when RMM coverage is thin. Still label Observed vs Documented correctly |

## Ticket creation (approval only)

| PSA | Create tool | Before create |
|---|---|---|
| Autotask | `autotask_create_ticket` | Search open duplicates with `autotask_search_tickets` |
| ConnectWise | `cw_create_ticket` | `cw_search_tickets` |
| HaloPSA | `halopsa_tickets_create` | `halopsa_tickets_list` / search |
| Syncro / others | Only if discovery returns a create-ticket tool | Same duplicate rule |

Never put secrets in ticket bodies. Reference change-set item IDs and non-secret evidence only.
