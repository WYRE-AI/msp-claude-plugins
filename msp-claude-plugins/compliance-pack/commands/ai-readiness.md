---
description: Read-only AI governance readiness review for a client, from live evidence in whatever tools are connected, with draft fixes for a tech to approve
argument-hint: "<client> [stage]"
arguments: [client, stage]
---

# AI Readiness

Reviews how well a client governs its use of AI: who owns the decisions, which
tools are approved, who can reach what, which data AI can see, whether use is
monitored, how rollout and support work, and whether people are prepared. It
reads whatever is connected through the gateway and changes nothing.

## Prerequisites

- Conduit MCP Gateway connected (`conduit`)
- At least one connected tool that can describe the client's identity,
  devices, documentation, or AI tools. More coverage gives a fuller result.
- Client identifiable by name in the connected systems

## Steps

1. **Discover available tools.** Call `conduit__search_tools` with capability
   queries (sign-in policies, applications and consent, installed software,
   documents and policies, sharing and labels, audit logs, tickets, AI
   administration). Never assume which vendors are connected. Name the
   families that have no connector.
2. **Resolve the client and stage.** Look the client up by name. If more than
   one tenant or system matches, ask which. Use `stage` (`foundation`,
   `established`, `advanced`); default to `foundation`, or to `established`
   when the client already uses AI. Stages are cumulative: `foundation` covers
   F checks, `established` covers F and E checks, and `advanced` covers all
   checks, whether the stage is the default or given.
3. **Run the `ai-governance-readiness` skill.** Gather evidence per check,
   label each piece Configured, Documented, or Stated, and judge each check
   Met, Partly met, Gap, or Not assessed.
4. **Score with coverage.** Show each area's score (Met plus half of Partly
   met, over assessed checks) next to its coverage. An area with no assessed
   checks shows its score as unavailable. Give
   an overall score only when coverage is at least 60 percent.
5. **Report.** Lead with contradictions and the top gaps, then the area
   summary, the full check table, and the drafts.
6. **Offer drafts.** Ticket text, an outline of AI use rules for staff,
   an allowed-tools list outline, and QBR talking points. The review files
   nothing. Filing is a separate step: if the tech asks to file a specific
   approved draft, say first that this writes one ticket to their ticketing
   system, search for an open duplicate, then create only that ticket.

## Arguments

| Argument | Required | Default | Description |
|---|---|---|---|
| `client` | Yes | none | The client or organization to review |
| `stage` | No | `foundation` (`established` if the client already uses AI) | `foundation`, `established`, or `advanced`. Each stage includes the checks of earlier stages |

## Examples

```
/compliance-pack:ai-readiness "Acme Corp"
```

```
/compliance-pack:ai-readiness "Meridian Health" established
```

## Output

A per-client report (see the skill's report template): contradictions, top
gaps, area scores with coverage, the full check table with evidence type and
source, a "Not assessed" list with what would close each, and drafts marked
"Draft for approval". No client system was changed.
