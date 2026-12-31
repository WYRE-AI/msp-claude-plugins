/**
 * Shared slug → display-label helper for the docs plugin generator.
 *
 * Known MSP/vendor acronyms keep their conventional casing. A small set of
 * consecutive pairs (EOL/EOS, EOL/KEV) are joined with "/" instead of a space.
 */

/** slug token (lowercase) → display form */
export const ACRONYM_CASING: Readonly<Record<string, string>> = Object.freeze({
  sla: 'SLA',
  eol: 'EOL',
  eos: 'EOS',
  kev: 'KEV',
  msp: 'MSP',
  rmm: 'RMM',
  psa: 'PSA',
  m365: 'M365',
  api: 'API',
  crm: 'CRM',
  ai: 'AI',
  bcdr: 'BCDR',
  saas: 'SaaS',
  csat: 'CSAT',
  cpq: 'CPQ',
  edr: 'EDR',
  mdr: 'MDR',
  siem: 'SIEM',
  vpn: 'VPN',
  dns: 'DNS',
  ssl: 'SSL',
  tls: 'TLS',
  qbr: 'QBR',
  mfa: 'MFA',
  bec: 'BEC',
  cve: 'CVE',
  gdap: 'GDAP',
});

/** `prev|curr` slug pairs that should render as PREV/CURR rather than "PREV CURR". */
const SLASH_JOIN_PAIRS: ReadonlySet<string> = new Set(['eol|eos', 'eol|kev']);

function titleCaseToken(raw: string): string {
  return raw.charAt(0).toUpperCase() + raw.slice(1);
}

/** Convert a slug like "api-patterns" / "eol-eos-flagging" to a display label. */
export function humanize(slug: string): string {
  const parts = slug.split('-').filter(Boolean);
  const words: string[] = [];
  for (let i = 0; i < parts.length; i++) {
    const raw = parts[i];
    const lower = raw.toLowerCase();
    const word = ACRONYM_CASING[lower] ?? titleCaseToken(raw);
    if (words.length > 0) {
      const prevLower = parts[i - 1].toLowerCase();
      if (SLASH_JOIN_PAIRS.has(`${prevLower}|${lower}`)) {
        words[words.length - 1] = `${words[words.length - 1]}/${word}`;
        continue;
      }
    }
    words.push(word);
  }
  return words.join(' ');
}
