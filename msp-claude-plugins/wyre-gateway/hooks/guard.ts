// wyre-guard: the pure rules behind hooks/register.tsx. No engine calls here,
// so the classification and redaction logic is easy to read and to test.

export const REDACTED = '[redacted]'

// mcp__<server>__<vendor>__<action>, where <server> is the Conduit connector.
// The gateway always emits a vendor segment (<slug>__<tool>, conduit__run_code),
// so mcp__<server>__<tool> with no vendor (conduit-blog, a wyre docs server) is
// some other MCP server and is not guarded.
// Matches the plugin-served connector (mcp__plugin_wyre-gateway_msp-mcp-gateway__...),
// the claude.ai-synced one (mcp__claude_ai_Conduit_Gateway__...) and hand-added
// servers whose name contains conduit, wyre or msp-gateway anywhere
// (conduit-prod, wyre-conduit-staging). Any other server name is not guarded.
const CONDUIT_SERVER = /conduit|wyre|msp-(?:mcp-)?gateway/i

// Vendor slug (first segment) to the label shown in the confirm dialog.
const DOMAIN: Record<string, string> = {
  autotask: 'PSA',
  'connectwise-psa': 'PSA',
  connectwise_psa: 'PSA',
  halopsa: 'PSA',
  superops: 'PSA',
  syncro: 'PSA',
  freshdesk: 'PSA',
  atera: 'PSA / RMM',
  'datto-rmm': 'RMM',
  datto_rmm: 'RMM',
  ninjaone: 'RMM',
  ncentral: 'RMM',
  itglue: 'Documentation',
  hudu: 'Documentation',
  cipp: 'Microsoft 365',
}

// Conduit names tools verb-first (get_ticket) or resource-first (tickets_get),
// so every word of the action is checked. Precedence: destructive, then write,
// then read. An action with none of these words (router, raw_request) is a
// write: unknown fails closed.
const DESTRUCTIVE_VERBS = new Set([
  'delete', 'archive', 'disable', 'reset', 'revoke', 'offboard', 'quarantine',
  'dismiss', 'remove', 'purge', 'wipe', 'terminate', 'isolate', 'run', 'resolve',
])

const WRITE_VERBS = new Set([
  'create', 'update', 'set', 'add', 'assign', 'edit', 'patch', 'send', 'close',
  'execute', 'raw', 'router', 'custom', 'mutation', 'start', 'cancel',
  'import', 'restore', 'publish', 'upload', 'invite', 'enable', 'sync', 'merge',
  'move', 'rename', 'approve', 'unarchive',
])

const READ_VERBS = new Set([
  'get', 'list', 'search', 'find', 'lookup', 'read', 'query', 'count', 'status', 'test',
  'check', 'ping', 'describe', 'show', 'my', 'audit', 'suggest', 'evaluate',
])

// Resource words that may sit beside a read verb without making the call a write.
// Unknown verbs (mitigate, reboot) next to a read word stay writes.
const READ_NOUNS = new Set([
  'ticket', 'tickets', 'device', 'devices', 'client', 'clients', 'threat', 'threats',
  'cve', 'log', 'logs', 'code', 'request', 'password', 'passwords', 'user', 'users',
  'agent', 'agents', 'organization', 'organizations', 'company', 'companies', 'site', 'sites',
  'alert', 'alerts', 'incident', 'incidents', 'asset', 'assets', 'contact', 'contacts',
  'invoice', 'invoices', 'statistics', 'billing', 'powerquery', 'job', 'jobs', 'policy',
  'policies', 'group', 'groups', 'role', 'roles', 'domain', 'domains', 'tenant', 'tenants',
  'mailbox', 'mailboxes', 'activity', 'activities', 'event', 'events', 'report', 'reports',
  'config', 'configuration', 'setting', 'settings', 'session', 'sessions', 'token', 'tokens',
  'key', 'keys', 'credential', 'credentials', 'secret', 'secrets', 'file', 'files', 'folder',
  'folders', 'note', 'notes', 'document', 'documents', 'account', 'accounts', 'member',
  'members', 'permission', 'permissions', 'access', 'health', 'info', 'detail', 'details',
  'summary', 'history', 'metric', 'metrics', 'usage', 'license', 'licenses', 'subscription',
  'subscriptions', 'vendor', 'vendors', 'product', 'products', 'service', 'services',
  'contract', 'contracts', 'opportunity', 'opportunities', 'quote', 'quotes', 'project',
  'projects', 'task', 'tasks', 'time', 'entry', 'entries', 'comment', 'comments',
  'attachment', 'attachments', 'tag', 'tags', 'category', 'categories', 'type', 'types',
  'priority', 'priorities', 'queue', 'queues', 'board', 'boards', 'quickjob', 'script',
  'scripts', 'patches', 'updates', 'software', 'hardware', 'network', 'networks', 'firewall',
  'endpoint', 'endpoints', 'host', 'hosts', 'server', 'servers', 'workstation', 'workstations',
  'mobile', 'phone', 'phones', 'application', 'applications', 'app', 'apps', 'process',
  'processes', 'bec',
])

export type ConduitCall = {
  vendor: string
  action: string
  domain: string
  kind: 'read' | 'write' | 'destructive'
}

// Returns null for a tool that does not come from the Conduit gateway.
export function classify(tool: string): ConduitCall | null {
  const [prefix, server = '', vendor, ...rawParts] = tool.split('__')
  if (prefix !== 'mcp' || !CONDUIT_SERVER.test(server) || !vendor || rawParts.length === 0) return null

  const raw = rawParts.join('__')
  // Conduit also names tools <vendor>_<action>: drop the repeated vendor.
  const action = raw.startsWith(`${vendor}_`) ? raw.slice(vendor.length + 1) : raw
  const words = action.split('_')

  let kind: ConduitCall['kind']
  if (words.some(w => DESTRUCTIVE_VERBS.has(w))) {
    kind = 'destructive'
  } else if (words.some(w => WRITE_VERBS.has(w))) {
    kind = 'write'
  } else if (
    words.some(w => READ_VERBS.has(w)) &&
    words.every(w => READ_VERBS.has(w) || READ_NOUNS.has(w))
  ) {
    kind = 'read'
  } else {
    kind = 'write'
  }

  return { vendor, action, domain: DOMAIN[vendor] ?? 'MSP', kind }
}

// Input fields that name a client. A write whose input names a different
// client than the active one is the Acme-data-to-Globex mistake this guards.
// tenantFilter is how every CIPP tool scopes the Microsoft 365 tenant.
const CLIENT_FIELD =
  /^(?:(?:company|client|customer|organi[sz]ation|org|tenant|site)(?:_?name)?|tenant_?filter|tenant_?id|default_?domain_?name)$/i

// CIPP fans out to every tenant on this value: always worth a warning.
const ALL_TENANTS = /^all_?tenants$/i

// Corporate and tenant-domain suffixes stripped before comparing client names.
// Trailing word forms first (Acme Inc); glued forms after (acmecorp.onmicrosoft.com).
const DOMAIN_SUFFIX =
  /\.(?:onmicrosoft\.com|com|net|org|io|co\.uk|biz|info|us)$/i
const GLUED_CORP_SUFFIX =
  /(?:corporation|company|gmbh|corp|inc|llc|ltd|llp|plc)$/
const CORP_TOKENS = new Set([
  'incorporated',
  'corporation',
  'company',
  'gmbh',
  'corp',
  'inc',
  'llc',
  'ltd',
  'llp',
  'plc',
  'lp',
  'co',
])

// Canonical client identity: letters/digits only, without trailing corp or domain suffixes.
// "Acme Inc" and "acmecorp.onmicrosoft.com" both become "acme"; "NotAcme Inc" stays "notacme".
// Leading corp words stay ("PLC Systems", "Inc Magazine"); a name that is only a
// corp token stays itself so "Company" and "Inc" never collapse to a shared empty id.
const canonicalize = (s: string): string => {
  let t = s.toLowerCase().trim().replace(DOMAIN_SUFFIX, '')
  const tokens = t.split(/[^a-z0-9]+/).filter(Boolean)
  while (tokens.length > 1 && CORP_TOKENS.has(tokens[tokens.length - 1]!)) {
    tokens.pop()
  }
  t = tokens.join('')
  const glued = t.replace(GLUED_CORP_SUFFIX, '')
  return glued.length > 0 ? glued : t
}

// Names in the tool input that do not match the active client.
export function mismatches(active: string, input: Record<string, unknown>): string[] {
  const want = canonicalize(active)
  return Object.entries(input).flatMap(([key, value]) =>
    CLIENT_FIELD.test(key) &&
    typeof value === 'string' &&
    value.trim() !== '' &&
    (ALL_TENANTS.test(value.trim()) || canonicalize(value) !== want)
      ? [value.trim()]
      : [],
  )
}

// The tool arguments: everything on the event but the engine's own keys.
export function toolInput(e: object): Record<string, unknown> {
  const { tool: _t, tool_use_id: _i, agentId: _a, consent: _c, requestMeta: _m, ...input } = e as Record<string, unknown>
  return input
}

// One line on what the call changes: the first few argument names, never values.
export function impact(call: ConduitCall, input: Record<string, unknown>): string {
  const fields = Object.keys(input).slice(0, 4).join(', ')
  const what = call.kind === 'destructive' ? 'Destructive' : 'Write'
  return `${what} in ${call.domain}${fields ? `, fields: ${fields}` : ''}`
}

// The secret word must end the key, at a word or camelCase boundary:
// client_secret, accessToken, apiKey, auth, key, session, jwt and admin_pin match;
// tokenExpiry, rootPath, footprint, spinner, accessKeyId and passwordNeverExpires do not.
// Lowercase run-together forms (accesstoken, clientsecret, authtoken, apikey) match too.
// Keys may end in "… value" (Client Secret Value, API Key Value, Token Value).
const SECRET_ROOT =
  '(?:pass(?:word|code|wd|phrase)?|pwd|secret|token|key|authorization|auth|otp|totp|mfa_?seed|set_?cookie|cookie|jwt|credentials?|session(?:_?token)?|pin(?:_?code)?)'
const SECRET_PREFIX =
  '(?:access|client|auth|api|refresh|id|bearer|signing|encryption|private|secret)'
const SECRET_WORD = new RegExp(
  `(?:^|_)(?:${SECRET_PREFIX}_?)?${SECRET_ROOT}(?:_?value)?s?$`,
)

function isSecretKey(key: string): boolean {
  const words = key
    .replace(/([a-z\d])([A-Z])/g, '$1_$2')
    .replace(/([A-Z]+)([A-Z][a-z])/g, '$1_$2')
    .replace(/[^A-Za-z\d]+/g, '_')
    .toLowerCase()
  return SECRET_WORD.test(words)
}

function luhn(digits: string): boolean {
  const d = digits.replace(/\D/g, '')
  if (d.length < 13 || d.length > 19) return false
  let sum = 0
  for (let i = 0; i < d.length; i++) {
    let n = Number(d[d.length - 1 - i])
    if (i % 2 === 1) n = n * 2 > 9 ? n * 2 - 9 : n * 2
    sum += n
  }
  return sum % 10 === 0
}

// A bare (unquoted) secret value runs to end-of-line or a delimiter (, ; |), not
// only the first word, so "password: my long pass phrase" redacts in full. It may
// not open an object or array, and must start with a non-whitespace character so a
// multi-word rule cannot take the space before ["X9"] as the value. In JSON text a
// quote ends it (it closes the string around it); in text decoded out of a JSON
// string a quote is an ordinary password character. Trade-off: in plain mode, JSON
// embedded after a prose prefix ('Result: {"note":"password=x","id":5}') loses the
// closing quote of the redacted value and no longer parses. The secret is still
// removed. Escape [ and ] inside the class: a leading [^] is "any char" in JS.
const bareValue = (plain: boolean) =>
  plain
    ? '[^\\r\\n,;|{}\\[\\]\\s][^\\r\\n,;|}\\]]*'
    : '[^\\r\\n,;|"{}\\[\\]\\s][^\\r\\n,;|"}\\]]*'

// Flat array of scalars ("api_key: ["X9"]", "password":["prefix]Hunter2"]).
// Quote-and-escape aware: ] or [ inside "..." or '...' does not end or nest the
// array. A quote opens a string only at element start (after [ or , and optional
// whitespace), so apostrophes in it's / O'Brien / X9's stay literal. An
// unterminated element-start quote redacts through end-of-line (never the first
// ], which would leak "Hunter2]" from password: ["prefix]Hunter2]). A 2,000-char
// line with no newline is ambiguous: throw so the guard fails closed. Bounded
// and linear (one forward pass, no backtracking). Nested [/{ outside quotes
// means not flat; return null so inner secret keys are scanned.
const FLAT_ARRAY_MAX = 2000
function matchFlatArray(text: string, start: number): string | null {
  if (text[start] !== '[') return null
  const max = Math.min(text.length, start + 1 + FLAT_ARRAY_MAX)
  let quote: '"' | "'" | null = null
  let quoteStart = -1
  let elementStart = true
  for (let i = start + 1; i < max; i++) {
    const ch = text[i]
    if (quote !== null) {
      if (ch === '\\' && i + 1 < max) {
        i++
        continue
      }
      if (ch === quote) quote = null
      continue
    }
    if (elementStart && (ch === ' ' || ch === '\t' || ch === '\r' || ch === '\n')) {
      continue
    }
    if (elementStart && (ch === '"' || ch === "'")) {
      quote = ch
      quoteStart = i
      elementStart = false
      continue
    }
    if (ch === '[' || ch === '{') return null
    if (ch === ']') return text.slice(start, i + 1)
    if (ch === ',') {
      elementStart = true
      continue
    }
    elementStart = false
  }
  // Unterminated element-start quote: redact through EOL after the opening
  // quote (never from [ — a leading [\n"secret] would otherwise stop at that
  // newline and leak the secret). Cap remains 2,000 chars from start.
  if (quote !== null && quoteStart >= 0) {
    const lineMax = Math.min(text.length, start + 1 + FLAT_ARRAY_MAX)
    for (let i = quoteStart + 1; i < lineMax; i++) {
      if (text[i] === '\n' || text[i] === '\r') return text.slice(start, i)
    }
    if (lineMax === text.length) return text.slice(start, text.length)
    throw new Error('wyre-guard: unterminated quoted flat-array value exceeds bound')
  }
  return null
}

// A backslash escapes any one character, a line terminator included, so a closing
// quote is found whenever one exists and "unclosed" really means "unclosed to the end".
const QUOTED_VALUE = String.raw`"(?:[^"\\]|\\[\s\S])*"`

// The letter(s) of a JSON escape (\n, \t, \u000a) that a key or word can follow
// with no word boundary between them, so "a\npassword: x" is still seen.
const ESCAPE_LETTER = '(?:[nrtbf]|u[0-9A-Fa-f]{4})'

// Every scan below is linear: the global pattern matches only a key and its
// separator, and the value is read (sticky, from where the separator ended) only
// for a secret key. A non-secret pair therefore costs its key, never its value.
//
// The scan rewrites only the value of a secret key. A non-secret pair is skipped
// without consuming its value, so "Creds: password=x" and
// "url=https://h/?a=1&password=x" still reach the pair inside. The key starts at a
// word boundary, so a long [\w-] run is scanned once, not once per character.
// A JSON value becomes the string "[redacted]", so the output still parses
// whether the original was a string, number or boolean. An object or array value
// is left alone: replacing only its opener would leave the rest dangling, and
// secret keys nested inside it are found by this same scan.
function scrubSecretPairs(text: string, plain: boolean): string {
  // Prefer => over a bare = so "API Key => secret" does not leave the value as "> secret".
  const pair = new RegExp(`("?)(?:(?<=\\\\)${ESCAPE_LETTER}|(?<![\\w-]))([\\w-]+)("?\\s*(?:=>|[:=])\\s*)`, 'g')
  const quoted = new RegExp(QUOTED_VALUE, 'y')
  const bare = new RegExp(bareValue(plain), 'y')
  const cookie = new RegExp(plain ? '[^\\r\\n]+' : '[^\\r\\n"]+', 'y')
  // A quoted value that never closes runs to the end of the text, and so would
  // every later one: after the first miss, stop trying quoted values.
  let noMoreQuoted = false
  let out = ''
  let from = 0
  for (let m = pair.exec(text); m; m = pair.exec(text)) {
    const [head, open, key, sep] = m
    if (!isSecretKey(key)) continue
    // Short keys that are also the last word of a multi-word label ("API Key",
    // "Client Secret"): when unquoted and preceded by a label word, the
    // multi-word rule already handled the pair. Matching again here would
    // re-scrub "**API Key:** [redacted]". Bare "token: x" / "key: x" still match.
    if (
      /^(?:key|secret|token|auth)$/i.test(key) &&
      open !== '"' &&
      /(?:api|secret|private|access|auth|client|signing|encryption|recovery|master|mfa|totp)[\s_.-]*$/i.test(
        text.slice(Math.max(0, m.index - 48), m.index),
      )
    ) {
      continue
    }

    const start = m.index + head.length
    quoted.lastIndex = bare.lastIndex = start
    let found: string | null = null
    if (text[start] === '"' && !noMoreQuoted) {
      const q = quoted.exec(text)
      noMoreQuoted = !q
      found = q?.[0] ?? null
    }
    // A cookie header holds several name=value pairs: take the rest of the line.
    if (found === null && /^(?:set[-_]?)?cookies?$/i.test(key)) {
      cookie.lastIndex = start
      found = cookie.exec(text)?.[0] ?? null
    }
    found ??= bare.exec(text)?.[0] ?? null
    // A flat array of scalars ("password":["x"]) is replaced whole. A nested array
    // is not matched: its inner secret keys are still found by this scan.
    let isArray = false
    if (!found && text[start] === '[' && !text.startsWith(REDACTED, start)) {
      found = matchFlatArray(text, start)
      isArray = found !== null
    }
    if (!found) continue

    // Quote the value when it was quoted or the key was a JSON key ("password":).
    // A key inside a string ("Password: x") has no closing quote of its own.
    const asString = found.startsWith('"') || isArray || (open === '"' && sep.startsWith('"'))
    out += text.slice(from, start) + (asString ? `"${REDACTED}"` : REDACTED)
    from = pair.lastIndex = start + found.length
  }

  return out + text.slice(from)
}

const looksLikeJson = (text: string) => /^\s*[{[]/.test(text)

// JSON.parse reads a number as a double, so re-serializing rewrites an ID above
// 2^53 (12345678901234567 becomes ...568) and a decimal such as 1.10 becomes 1.1.
// Structural redaction therefore parses each number token as a tagged string, and
// the tag is stripped again after JSON.stringify, so a number that is not redacted
// comes back exactly as written. One linear pass; strings are skipped whole.
// The tag is unguessable, so tool output cannot forge a tagged number.
const randomTag = (): string => {
  const c = (globalThis as { crypto?: { randomUUID?: () => string } }).crypto
  return (c?.randomUUID?.() ?? Math.random().toString(36).slice(2) + Date.now().toString(36)).replace(/[^A-Za-z0-9]/g, '')
}
const NUM_TAG = '__wyre_num_' + randomTag() + '_'
const NUM_TOKEN = /-?(?:0|[1-9]\d*)(?:\.\d+)?(?:[eE][+-]?\d+)?/y
const NUM_TAGGED = new RegExp('"' + NUM_TAG + '([-0-9.eE+]+)"', 'g')

function parseKeepingNumbers(text: string): unknown {
  const parts: string[] = []
  let from = 0
  let at = 0
  while (at < text.length) {
    const ch = text[at]
    if (ch === '"') {
      at++
      while (at < text.length && text[at] !== '"') at += text[at] === '\\' ? 2 : 1
      at++
    } else if (ch === '-' || (ch >= '0' && ch <= '9')) {
      NUM_TOKEN.lastIndex = at
      const num = NUM_TOKEN.exec(text)
      if (!num) {
        at++
        continue
      }
      parts.push(text.slice(from, at), '"' + NUM_TAG + num[0] + '"')
      at += num[0].length
      from = at
    } else {
      at++
    }
  }
  parts.push(text.slice(from))
  return JSON.parse(parts.join(''))
}

const restoreNumbers = (json: string) => json.replace(NUM_TAGGED, '$1')

// A JSON string with an escape (\n, \t, \", \\) is decoded before it is scrubbed,
// so its text is read as written: "a\npassword: x" is two lines, not a key
// "npassword". A string without an escape is already plain text. Decoded text
// that is itself JSON (a double-encoded payload) is parsed and redacted
// structurally, which reaches any depth of encoding.
function redactEscaped(literal: string): string {
  let decoded: string
  try {
    decoded = JSON.parse(literal)
  } catch (err) {
    // Ordinary non-JSON prose or a malformed literal: leave it. Unexpected
    // redaction failures must not be swallowed here (fail closed upstream).
    if (err instanceof SyntaxError) return literal
    throw err
  }
  if (typeof decoded !== 'string') return literal

  if (!looksLikeJson(decoded)) {
    const clean = redactText(decoded, true)
    return clean === decoded ? literal : JSON.stringify(clean)
  }

  let parsed: unknown
  try {
    parsed = parseKeepingNumbers(decoded)
  } catch (err) {
    // Decoded text that only looks like JSON ("[Info]\npassword: x") is prose:
    // scrub it as plain text rather than returning the literal unscrubbed.
    if (!(err instanceof SyntaxError)) throw err
    const clean = redactText(decoded, true)
    return clean === decoded ? literal : JSON.stringify(clean)
  }
  const clean = JSON.stringify(redact(parsed))
  return clean === JSON.stringify(parsed) ? literal : JSON.stringify(restoreNumbers(clean))
}

// Reads the string literals of JSON text one at a time, each from its own opening
// quote. A string that never closes runs to the end of the text, and so would every
// later one (the escapes pair up the same way from there on): stop at the first
// miss. A global regex would retry at every quote and run quadratic.
function scrubEscapedStrings(text: string): string {
  const literal = new RegExp(QUOTED_VALUE, 'y')
  let out = ''
  let from = 0
  for (let at = text.indexOf('"'); at >= 0; at = text.indexOf('"', literal.lastIndex)) {
    literal.lastIndex = at
    const found = literal.exec(text)
    if (!found) break

    if (found[0].includes('\\')) {
      out += text.slice(from, at) + redactEscaped(found[0])
      from = literal.lastIndex
    }
  }

  return out + text.slice(from)
}

// Each BEGIN takes the next END marker. With no END left, redact from that BEGIN
// through the end of the text (truncated key material must not reach the model).
// No later BEGIN can find an END either, so stop after that: a lazy regex would
// rescan to the end of the text per BEGIN.
function scrubPrivateKeys(text: string): string {
  const begin = /-----BEGIN [A-Z ]*PRIVATE KEY-----/g
  const end = /-----END [A-Z ]*PRIVATE KEY-----/g
  let out = ''
  let from = 0
  for (let b = begin.exec(text); b; b = begin.exec(text)) {
    end.lastIndex = begin.lastIndex
    if (!end.exec(text)) {
      out += text.slice(from, b.index) + REDACTED
      return out
    }

    out += text.slice(from, b.index) + REDACTED
    from = begin.lastIndex = end.lastIndex
  }

  return out + text.slice(from)
}

const replacing = (pattern: RegExp, replace: (...m: string[]) => string) => (text: string) =>
  text.replace(pattern, replace)

// Field names that hold the label of a name/value pair.
const LABEL_FIELD_KEYS = 'name|field|label|key|title|attribute|property|setting'

// First words of a multi-word secret label ("API Key", "Client Secret Value", "MFA Seed").
const LABEL_WORD = 'api|secret|private|access|auth|client|signing|encryption|recovery|master|mfa|totp'
// After the label: optional closing markdown/quotes, a separator (:, full-width
// colon, =, =>, or table |), optional closing markers again (**API Key:** and
// **API Key**:), spaces, and up to a few blank lines so a value after
// "Client Secret:\n\nX9" is still taken (bounded, stays linear).
const LABEL_MARK = '["\'*_]{0,3}'
const LABEL_SEP =
  `${LABEL_MARK}[ \\t\\u00a0]*(?:=>|[:\\uff1a=]|\\|)${LABEL_MARK}[ \\t\\u00a0]*(?:\\r?\\n[ \\t\\u00a0]*){0,4}`
const MULTI_WORD_LABEL = new RegExp(
  `(?:\\b|(?<=\\\\${ESCAPE_LETTER}))((?:(?:${LABEL_WORD})(?:[\\s_-]+(?:${LABEL_WORD})){0,2}[\\s_-]+(?:key|secret|token|seed|password|passphrase)(?:[\\s_-]+value)?|(?:key|secret|token|password|passphrase)[\\s_-]+value)${LABEL_SEP})`,
  'gi',
)

function scrubMultiWordLabels(text: string, plain: boolean): string {
  const label = new RegExp(MULTI_WORD_LABEL.source, 'gi')
  const quoted = new RegExp(String.raw`"(?:[^"\\\r\n]|\\[^\r\n]){0,200}"`, 'y')
  const bare = new RegExp(bareValue(plain), 'y')
  let out = ''
  let from = 0
  for (let m = label.exec(text); m; m = label.exec(text)) {
    const start = m.index + m[0].length
    quoted.lastIndex = bare.lastIndex = start
    let value: string | null = null
    if (text[start] === '"') value = quoted.exec(text)?.[0] ?? null
    if (!value && text[start] === '[' && !text.startsWith(REDACTED, start)) {
      value = matchFlatArray(text, start)
    }
    value ??= bare.exec(text)?.[0] ?? null
    if (!value || value === REDACTED || value === `"${REDACTED}"`) continue

    const asString = value.startsWith('"') || value.startsWith('[')
    out += text.slice(from, start) + (asString ? `"${REDACTED}"` : REDACTED)
    from = label.lastIndex = start + value.length
  }
  return out + text.slice(from)
}

const NAME_VALUE_LEAD = new RegExp(
  `("(?:${LABEL_FIELD_KEYS})"\\s*:\\s*"([^"\\\\\\r\\n]{1,100})"\\s*,\\s*(?:"[^"\\\\\\r\\n]{1,40}"\\s*:\\s*(?:"[^"\\\\\\r\\n]{0,100}"|[-\\w.]{1,40})\\s*,\\s*)?"(?:value|val)"\\s*:\\s*)`,
  'gi',
)

function scrubNameValuePairs(text: string, plain: boolean): string {
  const lead = new RegExp(NAME_VALUE_LEAD.source, 'gi')
  const quoted = new RegExp(String.raw`"(?:[^"\\\r\n]|\\[^\r\n]){0,200}"`, 'y')
  const bare = new RegExp(bareValue(plain), 'y')
  let out = ''
  let from = 0
  for (let m = lead.exec(text); m; m = lead.exec(text)) {
    const label = m[2]
    if (!label || !isSecretKey(label)) continue

    const start = m.index + m[1].length
    quoted.lastIndex = bare.lastIndex = start
    let value: string | null = null
    if (text[start] === '"') value = quoted.exec(text)?.[0] ?? null
    if (!value && text[start] === '[') value = matchFlatArray(text, start)
    value ??= bare.exec(text)?.[0] ?? null
    if (!value) continue

    out += text.slice(from, start) + `"${REDACTED}"`
    from = lead.lastIndex = start + value.length
  }
  return out + text.slice(from)
}

// Text decoded out of a JSON string (plain) has no string literals left to decode.
const buildRules = (plain: boolean): ((text: string) => string)[] => [
  ...(plain ? [] : [scrubEscapedStrings]),
  scrubPrivateKeys,
  replacing(/\bBearer\s+[A-Za-z0-9._~+/=-]{12,}/g, () => `Bearer ${REDACTED}`),
  // "Authorization: Basic dXNlcjpwYXNz": the whole value after the scheme goes, not
  // just the scheme word. The pair scan below would otherwise take only "Basic".
  replacing(
    /\b((?:proxy-)?authorization"?\s*[:=]\s*"?)(?:Basic|Bearer|Digest|Negotiate|NTLM|Token|ApiKey)\s+[^\s",;}\]]+/gi,
    (_all, lead) => `${lead}${REDACTED}`,
  ),
  replacing(/\beyJ[\w-]{8,}\.[\w-]{8,}\.[\w-]{8,}/g, () => REDACTED),
  replacing(/\b(?:AKIA|ASIA)[0-9A-Z]{16}\b/g, () => REDACTED),
  // Multi-word labels before the single-word pair scan: otherwise bare "Key"/"Secret"
  // (which are secret keys) would match inside "API Key" / "Client Secret" first and
  // leave the rest of a multi-word value or a "=>" tail exposed.
  // "API Key: sk_live_x", "Client Secret Value: x", "Token Value: x", "MFA Seed: x".
  // Flat arrays after the separator use matchFlatArray (quote/escape aware).
  text => scrubMultiWordLabels(text, plain),
  // "password": "x", password=x, api_key: x. Only a key that ends in a secret word counts.
  text => scrubSecretPairs(text, plain),
  // Prose: "The new password is Xy7!abc" (cipp_reset_password answers like this).
  replacing(
    new RegExp(`(?:\\b|(?<=\\\\${ESCAPE_LETTER}))(pass(?:word|code|wd)\\s+(?:is|was)(?:\\s*:)?\\s+)${bareValue(plain)}`, 'gi'),
    (_all, lead) => `${lead}${REDACTED}`,
  ),
  // A name/value object after a prose prefix ('Result: {"name":"Password","value":"x"}')
  // is not parsed as JSON, so match the pair as text: the label, at most one other
  // short field, then the value. Flat arrays use matchFlatArray. Bounded and linear.
  text => scrubNameValuePairs(text, plain),
  replacing(/\b\d{3}-\d{2}-\d{4}\b/g, () => REDACTED),
  // Cards: only a grouped number (4-4-4-4 or Amex 4-6-5, spaces or dashes) that
  // passes Luhn. Bare digit runs are never touched: about 1 in 10 timestamps and
  // numeric IDs pass Luhn by chance, and those must reach the model intact.
  replacing(/\b\d{4}([ -])\d{4}\1\d{4}\1\d{1,7}\b|\b\d{4}([ -])\d{6}\2\d{5}\b/g, m => (luhn(m) ? REDACTED : m)),
]

const JSON_RULES = buildRules(false)
const PLAIN_RULES = buildRules(true)

// `plain` marks text that was decoded out of a JSON string.
export function redactText(text: string, plain = false): string {
  return (plain ? PLAIN_RULES : JSON_RULES).reduce((out, rule) => rule(out), text)
}

// JSON text is scrubbed as text first, which keeps its formatting and every
// numeric literal exactly as written. If the parsed result still holds a secret
// the text scan cannot see (a secret key holding an array or object, or a key
// written with \u escapes such as "pass\u0077ord"), it is redacted structurally
// and re-serialized instead.
function redactJsonText(value: string): string {
  const textual = redactText(value)
  let parsed: unknown
  try {
    parsed = parseKeepingNumbers(value)
  } catch (err) {
    // Ordinary non-JSON text: keep the textual scrub. Redaction errors propagate.
    if (err instanceof SyntaxError) return textual
    throw err
  }
  let again: unknown
  try {
    again = JSON.parse(textual)
  } catch (err) {
    // The text scan left invalid JSON; use the structural result instead.
    if (!(err instanceof SyntaxError)) throw err
    return restoreNumbers(JSON.stringify(redact(parsed)))
  }
  // redact() failures must propagate so register.tsx can withhold the result.
  if (JSON.stringify(redact(again)) === JSON.stringify(again)) return textual
  return restoreNumbers(JSON.stringify(redact(parsed)))
}

const LABEL_FIELD = new RegExp('^(?:' + LABEL_FIELD_KEYS + ')$', 'i')

// Walks any tool result (MCP content blocks, structuredContent, plain strings):
// strings are scrubbed, and any value under a secret-looking key (a string,
// number, boolean, array or object) is dropped whole. Non-secret numbers stay.
export function redact(value: unknown, key = ''): unknown {
  if (value !== null && value !== undefined && key !== '' && isSecretKey(key)) return REDACTED
  if (typeof value === 'string') {
    // Text that is not JSON may still hold escaped JSON strings: decode them first.
    return looksLikeJson(value) ? redactJsonText(value) : redactText(scrubEscapedStrings(value), true)
  }
  if (Array.isArray(value)) return value.map(item => redact(item, key))
  if (value !== null && typeof value === 'object') {
    const entries = Object.entries(value)
    // {"name": "API Key", "value": "..."}: the label names the secret, the value is the secret.
    const labelled = entries.some(
      ([k, v]) => LABEL_FIELD.test(k) && typeof v === 'string' && v.length <= 100 && isSecretKey(v),
    )
    return Object.fromEntries(
      entries.map(([k, v]) => [
        k,
        labelled && /^(?:value|val)$/i.test(k) && v !== null && v !== undefined ? REDACTED : redact(v, k),
      ]),
    )
  }
  return value
}
