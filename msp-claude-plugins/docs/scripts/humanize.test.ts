/**
 * Unit assertions for docs feature-label humanize().
 * Run: npx tsx scripts/humanize.test.ts
 */
import assert from 'node:assert/strict';
import { humanize } from './humanize.ts';

const cases: Array<[string, string]> = [
  ['sla-escalation-playbooks', 'SLA Escalation Playbooks'],
  ['eol-eos-flagging', 'EOL/EOS Flagging'],
  ['patch-eol-kev-risk-ranking', 'Patch EOL/KEV Risk Ranking'],
  ['saas-alerts', 'SaaS Alerts'],
  ['datto-saas-protection', 'Datto SaaS Protection'],
  ['spanning-saas-backup', 'Spanning SaaS Backup'],
  ['csat-qbr-summary', 'CSAT QBR Summary'],
  ['api-patterns', 'API Patterns'],
  ['msp-tool-compromise-response', 'MSP Tool Compromise Response'],
  ['shadow-ai', 'Shadow AI'],
  ['bec-response', 'BEC Response'],
];

for (const [slug, expected] of cases) {
  assert.equal(humanize(slug), expected, `humanize(${JSON.stringify(slug)})`);
}

console.log(`✔ humanize() assertions passed (${cases.length} cases)`);
