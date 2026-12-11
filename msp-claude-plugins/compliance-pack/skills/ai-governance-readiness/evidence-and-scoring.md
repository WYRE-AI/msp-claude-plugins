# Evidence and Scoring

## Result labels

| Result | Meaning |
|---|---|
| Met | The evidence type required for the check is present, current, and covers all in-scope users or systems |
| Partly met | Some of it, some users or systems, an old record, or only Stated evidence |
| Gap | Evidence shows it is missing, or live evidence contradicts a record |
| Not assessed | No source, no data, a failed call, or a family that is not connected. Always give the reason |

## Evidence types

| Type | What it is | Weight |
|---|---|---|
| Configured | A live tool shows the setting or state now | Highest |
| Documented | A record, policy, or ticket says it | Proves the paper exists. It does not prove practice |
| Stated | The client or a tech told you | Lowest. Record who and when |

Checks about having a decision, an owner, a list, or a plan can be Met on
Documented evidence if the record is current. Checks about a setting,
enforcement, or behavior need Configured evidence to be Met. Stated evidence
alone never makes a check Met. It caps the check at Partly met.

## Contradictions

When a document says one thing and a live setting shows another, mark the
check Gap, show both pieces of evidence side by side, and put it in the
"Contradictions" section at the top of the report.

## Review window

Treat evidence as current when it falls inside the window below. Older
evidence caps the check at Partly met and the report shows its date.

| Evidence | Window |
|---|---|
| Live settings | Read during this run |
| Reviews, scans, and exports | 90 days |
| Policies and standards | 12 months, or since the last material change |
| Training and acknowledgements | 12 months |

## Scoring

1. For each area, count checks that are applicable at the stage reviewed.
   Stages are cumulative: Foundation covers F checks, Established covers F
   and E checks, and Advanced covers all checks.
2. Coverage = assessed checks divided by applicable checks.
3. Area score = (Met checks plus half of Partly met checks) divided by
   assessed checks. If an area has no assessed checks, do not calculate a
   score: report "Score unavailable, coverage 0 percent" and name the
   families or manual evidence that would let it be assessed.
4. Show the score and the coverage together, for example "What AI can reach: 40
   percent met, coverage 71 percent."
5. Give an overall score only when overall coverage is at least 60 percent.
   Otherwise write "Not enough evidence for an overall score" and list the
   families to connect or the manual evidence to gather.
6. Never raise a score to offset a Gap in another area. Report the lowest
   area scores first.

Scores are a conversation aid for a QBR. They are not a certification and
not a claim that the client complies with any law or standard.
