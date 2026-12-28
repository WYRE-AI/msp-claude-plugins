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
| CIPP | `cipp_list_tenants`, `cipp_get_tenant_details`, `cipp_list_users`, `cipp_list_licenses`, `cipp_list_csp_licenses`, `cipp_list_mfa_users`, `cipp_list_domain_health`, `cipp_list_conditional_access_policies` | Multi-tenant. Resolve by exact tenant name or exact primary domain only, never substring. Bind every call to the resolved tenant ID; when mapping that tenant to Hudu/IT Glue/PSA/RMM, require exactly one match or stop and ask |
| microsoft-graph | `microsoft_graph_suggest_queries`, then `microsoft_graph_get`; `microsoft_graph_list_properties` for schema | Single-tenant RAG loop. Never invent Graph URLs. Do not call `request_access` unless the user asks. Confirm the signed-in tenant matches the resolved client before using results |

## Backup (observed)

| Connector | Read tools | Notes |
|---|---|---|
| Cove | `cove_devices_list`, `cove_device_get`, `cove_profiles_list`, `cove_device_statistics_list` | Backup device and profile inventory |
| Datto BCDR | `datto_bcdr_list_devices`, `datto_bcdr_get_device`, `datto_bcdr_list_assets`, `datto_bcdr_list_backups`, `datto_bcdr_list_activity` | Appliance and backup history |
| Datto SaaS Protection | `datto_saas_list_domains`, `datto_saas_list_seats`, `datto_saas_list_applications`, `datto_saas_get_backup_stats` | SaaS seat and domain coverage |
| Axcient | `axcient_list_clients`, `axcient_list_devices`, `axcient_list_devices_by_client`, `axcient_get_device`, `axcient_get_job_history` | Client-scoped devices and job history |
| Acronis | `acronis_search`, `acronis_fetch_tenant`, `acronis_fetch_tenants_batch` | Tenant-oriented; map to the resolved client tenant ID and drop any result whose tenant does not match |

## Documentation systems

Conduit enforcement tiers on write, archive, and ticket tools below are
taken from each vendor plugin's `GOVERNANCE.md` in this repo (IT Glue,
Hudu, Autotask, ConnectWise Manage, HaloPSA, Syncro). Confirm the live
grant in Conduit's access editor before apply. If a tool's tier is not
stated in those docs, say so and verify in Conduit's live tool catalog
before apply.

### IT Glue (unprefixed tool names)

| Role | Tools | Notes |
|---|---|---|
| Read orgs / configs / docs | `search_organizations`, `get_organization`, `search_configurations`, `get_configuration`, `search_documents`, `get_document`, `list_document_folders`, `list_document_sections`, `itglue_health_check` | Configurations and documents are the Documented sources for this skill |
| Password metadata only | `search_passwords` | Admin tier (`admin`). Metadata only. Never call `get_password` |
| **Do not call** | `search_flexible_assets`, `list_flexible_asset_types` | Read-tier flexible-asset search can return password-type field values into the session. Flexible-asset domains are Not assessed here |
| Approved document writes | `create_document` (`write`), `create_document_section` (`write`), `update_document_section` (`write`), `unarchive_document` (`write`) | After MSP chat approval naming CS-IDs and platform IT Glue. Scope every write to the resolved organization ID. Section edits are staged until a human publishes. Tiers from `kaseya/it-glue/GOVERNANCE.md` |
| Publish (visibility) | `publish_document` (`write`) | **Out of scope for this skill.** Do not call it. A human may publish in the IT Glue UI only after verifying the full pending revision and only after an MSP chat message with an explicit publish approval line naming the CS-ID or document ID. Tier from `kaseya/it-glue/GOVERNANCE.md` |
| Approved archive (documents) | `archive_document` (`write`) | Soft hide. Prefer over any delete. Delete presentation group; enforcement tier is still `write` per `kaseya/it-glue/GOVERNANCE.md` |
| **Gap: configuration create / update / archive** | None exposed in the classified Conduit surface (20 tools) | Propose configuration field creates/updates/archives in the change set and draft a ticket; do not invent `create_configuration`, `update_configuration`, or `archive_configuration` |
| **Gap: flexible asset create / update** | None exposed; reads also out of scope for this skill | Propose only via ticket if the MSP tracks FA outside this sync |
| **Gap: contacts** | No contact tools | Contact data is not directly readable; treat PSA contacts as Observed and IT Glue contact completeness as Not assessed unless returned inside another record |
| **Gap: locations** | No location tools | Use organization fields only |

Never call `delete_document` or `delete_document_section`.

### Hudu

| Role | Tools | Notes |
|---|---|---|
| Read | `hudu_list_companies`, `hudu_get_company`, `hudu_list_assets`, `hudu_get_asset`, `hudu_list_asset_layouts`, `hudu_get_asset_layout`, `hudu_list_articles`, `hudu_get_article`, `hudu_list_websites`, `hudu_get_website`, `hudu_list_folders`, `hudu_list_relations`, `hudu_list_activity_logs` | Primary asset and article reads. Filter assets, articles, and websites to the resolved Hudu company ID |
| Password metadata | `hudu_list_asset_passwords` | Admin tier (`admin`). Never call `hudu_get_asset_password` |
| Approved writes | `hudu_create_asset` (`write`), `hudu_update_asset` (`write`), `hudu_create_article` (`write`), `hudu_update_article` (`write`), `hudu_create_website` (`write`), `hudu_update_website` (`write`) | After MSP chat approval naming CS-IDs and platform Hudu. One platform at a time. Always set or verify the target company ID matches the resolved client. On every Hudu create/update (articles, assets, websites, asset fields, any free-text field): HTML-escape `<`, `>`, and `&`, and neutralize markdown link and image syntax so imported content cannot inject markup or links (rule 11). Before article update, re-read and abort if the body no longer matches the approved "from" content. Tiers from `hudu/hudu/GOVERNANCE.md` |
| Approved archive | `hudu_archive_asset` (`write`), `hudu_archive_article` (`write`) | Prefer archive. Never call `hudu_delete_asset`, `hudu_delete_article`, `hudu_delete_website`, `hudu_delete_company`, or `hudu_delete_asset_password`. Delete presentation group; enforcement tier is still `write` per `hudu/hudu/GOVERNANCE.md` |
| **Out of scope: company-level writes** | Do not call `hudu_create_company`, `hudu_update_company`, or `hudu_archive_company` | Company create/update/archive can hide or reshape a whole client's documentation set. Leave company-level work to a human outside this skill |

Do not call `hudu_update_asset_layout` from this skill (schema blast radius).

## PSA as documentation system (when that is the CI store)

| Connector | Read (docs / contacts / sites) | Write path for CI updates | Notes |
|---|---|---|---|
| Autotask | `autotask_search_companies`, `autotask_search_contacts`, `autotask_search_configuration_items`, `autotask_get_company_site_configuration` | **Gap:** no configuration-item create/update tool | Propose CI field updates only; file a draft PSA ticket for a human to apply. Never invent a CI write. Ticket create after MSP chat approval: `autotask_create_ticket` (`write`, from `kaseya/autotask/GOVERNANCE.md`; duplicate search first). Filter every search by the resolved company ID |
| ConnectWise Manage | `cw_search_companies`, `cw_get_company`, `cw_search_contacts`, `cw_get_contact`, `cw_search_configurations`, `cw_get_configuration` | **Gap:** no configuration create/update tool | Propose CI updates only; ticket for a human. Tickets: `cw_create_ticket` (`write`, from `connectwise/manage/GOVERNANCE.md`) after MSP chat approval. Filter by the resolved company ID |
| HaloPSA | `halopsa_clients_list`, `halopsa_clients_get`, `halopsa_clients_search`, `halopsa_assets_list`, `halopsa_assets_get`, `halopsa_assets_search`, `halopsa_assets_list_types` | **Gap:** no asset create/update tool; write surface is tickets/clients only | Propose asset field updates only; ticket via `halopsa_tickets_create` (`write`, from `halopsa/halopsa/GOVERNANCE.md`) after MSP chat approval. Filter assets by the resolved client ID. **Gap:** no dedicated sites list/get tool in the classified read set; site placement on assets is Not assessed unless the asset payload includes it |

## Optional enrichment (never required)

| Connector | Read tools | Use |
|---|---|---|
| Liongard | `liongard_environments_list`, `liongard_systems_list`, `liongard_inventory_devices`, `liongard_inventory_device_get` | Extra Observed evidence when RMM coverage is thin. Still label Observed vs Documented correctly |

## Ticket creation (approval only)

PSA ticket creates need their own MSP chat approval that names the PSA as
the platform and the CS-IDs or draft ticket IDs. An approval that named
Hudu or IT Glue never covers ticket creation. One platform per approval.

| PSA | Create tool (Conduit tier) | Before create |
|---|---|---|
| Autotask | `autotask_create_ticket` (`write`; `kaseya/autotask/GOVERNANCE.md`) | Search open duplicates with `autotask_search_tickets` |
| ConnectWise | `cw_create_ticket` (`write`; `connectwise/manage/GOVERNANCE.md`) | `cw_search_tickets` |
| HaloPSA | `halopsa_tickets_create` (`write`; `halopsa/halopsa/GOVERNANCE.md`) | `halopsa_tickets_list` / search |
| Syncro | `syncro_tickets_create` (`write`; `syncro/syncro-msp/GOVERNANCE.md`) when discovery lists it | Same duplicate rule |
| Other PSAs | Only if discovery returns a create-ticket tool; verify tier in Conduit's live tool catalog before apply when that tool is not named in this repo's `GOVERNANCE.md` | Same duplicate rule |

Never put secrets in ticket bodies or error quotes. Reference change-set item IDs and non-secret evidence only. Redact credentials found in free text or API errors before quoting.
