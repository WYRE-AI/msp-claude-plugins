---
description: Check Liongard connectivity and return system health summary
argument-hint: ""
arguments: []
---

# Liongard Health Check

Check Liongard API connectivity and return an overall system health summary including environment count, agent status, and recent detections.

## Prerequisites

- A configured Conduit Liongard connection, or a registered self-hosted gateway
- Credentials are stored by Conduit or the gateway, not in local environment variables
- User must have read permissions
- `liongard_detections_list` requires the Conduit `admin` tier; a read-tier
  operator should receive a partial summary when detections are denied

## Steps

1. **Verify API connectivity**
   - Call `liongard_environments_count`

2. **Get environment summary**
   - Call `liongard_environments_list` with `page` and `pageSize`
   - Summarize total, active, and inactive environments

3. **Get agent status summary**
   - Call `liongard_agents_list` with `page` and `pageSize`
   - Summarize online, offline, and error agent counts

4. **Get recent detections**
   - Call `liongard_detections_list` with `startDate`, `endDate`, and a filter
     for the last 24 hours
   - Use `page` and `pageSize`; loop while the response reports `HasMoreRows`
   - Sum detections by severity across every returned page

5. **Format results in a clear summary table**
   - Display connectivity status
   - Show environment counts
   - Show agent online/offline breakdown
   - Show detection summary by severity
   - Label the detection breakdown as partial if the read-tier operator is denied
     the admin-tier `liongard_detections_list` call

6. **Format results in a clear summary table**
   - Display connectivity status
   - Show environment counts
   - Show agent online/offline breakdown
   - Show detection summary by severity

## Parameters

This command takes no parameters.

## Examples

### Basic Usage

```
/liongard-health-check
```

## Output

```
Liongard Health Check
=====================

Connection:     OK (Liongard MCP reachable)

Environments
--------------------------------------------
Total:          150
Active:         142
Inactive:       8

Agents
--------------------------------------------
Total:          45
Online:         42
Offline:        3

Recent Detections (Last 24 Hours)
--------------------------------------------
Total:          12
Critical:       0
High:           2
Medium:         5
Low:            5

Status: HEALTHY
```

### Unhealthy Example

```
Liongard Health Check
=====================

Connection:     FAILED (401 Unauthorized)

Error: Liongard authentication failed.

Steps to resolve:
1. Verify the Conduit connection or self-hosted gateway credential is valid
2. Verify the key has not been revoked in Liongard
3. Generate a replacement token from **Profile > Account Settings > Access Tokens**
   and update the Conduit connection or gateway
```

### Degraded Example

```
Liongard Health Check
=====================

Connection:     OK (Liongard MCP reachable)
Instance:       Connected through Liongard MCP

Environments
--------------------------------------------
Total:          150
Active:         142
Inactive:       8

Agents
--------------------------------------------
Total:          45
Online:         38
Offline:        7   ** WARNING: 7 agents offline **

Recent Detections (Last 24 Hours)
--------------------------------------------
Total:          28
Critical:       3   ** ACTION REQUIRED **
High:           8
Medium:         10
Low:            7

Status: DEGRADED - 7 offline agents, 3 critical detections
```

### Admin Access Required

If `liongard_detections_list` returns a permission error, produce a partial
health summary. Report all available environment and agent data, mark the
detection section as unavailable, and do not report `HEALTHY` from partial data.

## Error Handling

### Authentication Failed

```
Liongard Health Check: FAILED

Error: Authentication failed (401 Unauthorized)

Please verify the Conduit connection or self-hosted gateway credential.

If the connection is valid, regenerate the Liongard token from
**Profile > Account Settings > Access Tokens** and update the connection or gateway.
```

### Connection Error

```
Liongard Health Check: FAILED

Error: Unable to connect to acmemsp.app.liongard.com

Possible causes:
- Invalid instance name
- Network connectivity issue
- Liongard service outage

Check https://status.liongard.com for service status.
```

### Rate Limited

```
Liongard Health Check: PARTIAL

Warning: Rate limited during health check. Partial results shown.

Connection:     OK (Liongard MCP reachable)
Environments:   150 total
Agents:         (rate limited - try again in 30s)
Detections:     (rate limited - try again in 30s)
```

## Related Commands

- `/liongard-environment-summary` - Detailed view of a specific environment
