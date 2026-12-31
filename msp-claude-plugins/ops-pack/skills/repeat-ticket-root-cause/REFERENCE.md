# Repeat Ticket Root Cause — Reference

## Grouping keys

| Key | What a cluster usually means | Typical permanent fix |
|---|---|---|
| Device (configuration item or asset linked to the ticket) | Failing hardware, a bad image, a leftover driver | Replace, reimage, retire |
| User (contact) | Training gap, a profile problem, or a user who is simply the only one who reports | Fix the profile, train, or confirm it is not a pattern |
| Issue type (normalized subject, plus category and sub-category) | Systemic: a bad patch, a flaky service, a missing standard | Change the standard, the patch ring or the service, then document it |

Cluster issue-type matches across devices before applying the device key. "VPN"
tickets across many users and devices are an issue-type pattern. The same three
tickets on one device are a device pattern. Report the key that explains the
most tickets first.

## Pulling the 90-day ticket history

Discover the connected PSA's tools with `conduit__search_tools` first. The
window is 90 days of tickets in all statuses. Open tickets matter as much as
closed ones: the latest "return" is often still open. Pull per client, not
account-wide. Linking tickets to assets is the strongest grouping signal and
the most unevenly filled field, so report what share of tickets had a linked
device.

| PSA | Tool | How to reach every ticket in the window |
|---|---|---|
| Autotask | `autotask_search_tickets` | Defaults to open tickets only and `pageSize: 25`; `page` is ignored. Pass `pageSize: 500` on every call. Make one call with `status` omitted plus `createdAfter`, `companyID`, and `pageSize: 500` (open tickets), then one call per closed status ID (same `pageSize`). Discover status IDs with `autotask_list_ticket_statuses`. Compare the returned count to the requested `pageSize`: if it is `>= pageSize` (500), treat the window as truncated, split with `createdBefore`/`createdAfter`, and pull the rest of the 90-day range. If a split window still returns `>= pageSize`, mark that client's history partial and exclude it from cross-client ranking. Linked CI and notes need `autotask_get_ticket_details` per ticket. |
| ConnectWise PSA | `cw_search_tickets` | Use `conditions` with a date and a client filter and no status filter, for example `dateEntered > [<today minus 90 days>] AND company/id = <id>`. Page with `page` and `pageSize` up to 1000. Configurations per ticket come from `cw_get_ticket_configurations`. |
| HaloPSA | `halopsa_tickets_list` | Omit both `closed_only` and `open_only` (or call once with each), with `client_id` and `dateoccurred_start` / `dateoccurred_end`, paged with `page_no`. |
| SuperOps | `superops_tickets_list` | Filters by status, priority, client and technician, but has no date filter, and defaults to Resolved and Closed. Omit the `status` filter per client so tenant-defined custom statuses are included, drop tickets outside the window yourself, and exclude only void/cancelled/spam/merged tickets client-side if needed. |

## Create-ticket tools (Conduit tiers)

Verified from each vendor's `GOVERNANCE.md`. Create a draft only after a
technician approves. All four are Conduit **`write`**.

| PSA | Tool | Conduit tier | Source |
|---|---|---|---|
| Autotask | `autotask_create_ticket` | `write` | `kaseya/autotask/GOVERNANCE.md` |
| ConnectWise PSA | `cw_create_ticket` | `write` | `connectwise/manage/GOVERNANCE.md` |
| HaloPSA | `halopsa_tickets_create` | `write` | `halopsa/halopsa/GOVERNANCE.md` |
| SuperOps | `superops_tickets_create` | `write` | `superops/superops-ai/GOVERNANCE.md` |

### Autotask create fields

The Autotask draft needs `companyID`, `title` and `description`, plus
`dueDateTime` unless the category supplies a default due date, or the create
is rejected. Where the PSA has a Problem ticket type (`autotask_create_ticket`
takes a `ticketType` picklist value; discover valid IDs with
`autotask_get_field_info`), use it. Otherwise create a normal ticket and prefix
the title with "Problem:".

## Report example

```
Acme Co: 3 patterns, 17 tickets of 64 in the last 90 days (27%)

1. Issue type: VPN client fails after patching (9 tickets, 7 users, 5 dates)
   Cadence: 8 of 9 created within 3 days after the second Tuesday
   Same workaround each time: reinstall VPN client (9 of 9 resolutions)
   Likely root cause: patch ring pushes the OS update before the VPN client
   update. Evidence: ticket notes on #48213, #48977, #49510.
   Proposed permanent fix: hold the VPN client in the same patch ring as the
   OS update, or move it ahead of it.
   Time cost: 11.5 h logged
```
