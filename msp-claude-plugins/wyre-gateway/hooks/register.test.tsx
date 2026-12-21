import { expect, test } from 'claude-code/testing'

import { classify, mismatches, redact, redactText, toolInput } from './guard'

const UPDATE = 'mcp__plugin_wyre-gateway_msp-mcp-gateway__autotask__autotask_update_ticket'
const SEARCH = 'mcp__plugin_wyre-gateway_msp-mcp-gateway__autotask__autotask_search_tickets'

async function start($: any, on: any, answer: string | Error, result?: () => unknown) {
  const asked: string[] = []
  on('command.register', () => ({ value: { command: 'client' } }))
  on('session.start', (_: any, e: any) => ({ cwd: e.cwd }))
  on('ui.status', () => ({ value: undefined }))
  on('tool.call', (_: any, e: any) => {
    if (e.tool === 'AskUserQuestion') {
      asked.push(JSON.stringify(e))
      if (answer instanceof Error) throw answer
      return { result: { questions: e.questions, answers: { [e.questions[0].question]: answer } } }
    }

    return {
      result: result?.() ?? { content: [{ type: 'text', text: '{"password":"hunter2","id":7}' }], isError: false },
    }
  })
  await $.session.start({ cwd: '/', surface: 'terminal', isInteractive: true })

  return asked
}

test('classify reads gateway tool names of both shapes', async () => {
  expect(classify(UPDATE)).toMatchObject({ vendor: 'autotask', action: 'update_ticket', domain: 'PSA', kind: 'write' })
  expect(classify(SEARCH)?.kind).toBe('read')
  expect(classify('mcp__conduit__datto-rmm__datto_run_quickjob')).toMatchObject({ domain: 'RMM', kind: 'destructive' })
  expect(classify('mcp__conduit__autotask__autotask_router')?.kind).toBe('write')
  expect(classify('mcp__conduit__halopsa__halopsa_tickets_list')?.kind).toBe('read')
  expect(classify('mcp__conduit__superops__superops_tickets_log_time')?.kind).toBe('write')
  expect(classify('mcp__conduit__cipp__cipp_reset_password')?.kind).toBe('destructive')
  expect(classify('mcp__conduit__conduit__audit_log')?.kind).toBe('read')
  expect(classify('mcp__conduit__x__set_status')?.kind).toBe('write')
  expect(classify('mcp__claude_ai_Conduit__autotask__autotask_update_ticket')).toMatchObject({ vendor: 'autotask', kind: 'write' })
  expect(classify('mcp__wyre__cipp__cipp_reset_password')?.kind).toBe('destructive')
  expect(classify('mcp__msp-gateway__autotask__autotask_update_ticket')?.kind).toBe('write')
  expect(classify('mcp__conduit-prod__autotask__autotask_update_ticket')?.kind).toBe('write')
  expect(classify('mcp__wyre-conduit-staging__autotask__autotask_update_ticket')?.kind).toBe('write')
  expect(classify('mcp__claude_ai_Conduit_Gateway__autotask__autotask_update_ticket')?.kind).toBe('write')
  // Other MCP servers whose name merely contains conduit or wyre: no vendor segment.
  expect(classify('mcp__conduit-blog__list_posts')).toBeNull()
  expect(classify('mcp__claude_ai_Wyre_Docs__search_docs')).toBeNull()
  expect(classify('mcp__conduit__conduit__run_code')).toMatchObject({ vendor: 'conduit', kind: 'destructive' })
  expect(classify('mcp__other__thing__update')).toBeNull()
  expect(classify('Bash')).toBeNull()
  // Mixed-name tools: a read word next to an unknown verb is a write, not a read.
  expect(classify('mcp__conduit__sentinelone__mitigate_threat')?.kind).toBe('write')
  expect(classify('mcp__conduit__ninjaone__device_status_reboot')?.kind).toBe('write')
  expect(classify('mcp__conduit__ninjaone__device_status')?.kind).toBe('read')
  // CIPP BEC check is read-only; remediate/mitigate/delete stay write/destructive.
  expect(classify('mcp__conduit__cipp__cipp_check_bec')?.kind).toBe('read')
  expect(classify('mcp__conduit__cipp__check_bec')?.kind).toBe('read')
  expect(classify('mcp__conduit__cipp__cipp_bec_check')?.kind).toBe('read')
  expect(classify('mcp__conduit__cipp__cipp_remediate_bec')?.kind).toBe('write')
  expect(classify('mcp__conduit__cipp__mitigate_bec')?.kind).toBe('write')
  expect(classify('mcp__conduit__cipp__cipp_delete_bec')?.kind).toBe('destructive')
})

test('mismatches flags a client name that is not the active one', async () => {
  expect(mismatches('Acme', { companyName: 'Globex Corp', title: 'x' })).toEqual(['Globex Corp'])
  expect(mismatches('Acme', { companyName: 'Acme Inc' })).toEqual([])
  // Substring containment is not identity: NotAcme must warn even though it contains "acme".
  expect(mismatches('Acme', { companyName: 'NotAcme Inc' })).toEqual(['NotAcme Inc'])
  expect(mismatches('Acme', { companyName: 'acmecorp.onmicrosoft.com' })).toEqual([])
  // Corp tokens strip only as trailing suffixes, and never when that would empty the name.
  expect(mismatches('Company', { companyName: 'Inc' })).toEqual(['Inc'])
  expect(mismatches('LP', { companyName: 'PLC' })).toEqual(['PLC'])
  expect(mismatches('PLC Systems', { companyName: 'Systems' })).toEqual(['Systems'])
  expect(mismatches('Inc Magazine', { companyName: 'Magazine' })).toEqual(['Magazine'])
})

test('mismatches flags a CIPP tenant that is not the active client, and allTenants', async () => {
  expect(mismatches('Acme', { tenantFilter: 'globex.onmicrosoft.com', userId: 'u1' })).toEqual(['globex.onmicrosoft.com'])
  expect(mismatches('Acme Corp', { tenantFilter: 'acmecorp.onmicrosoft.com' })).toEqual([])
  expect(mismatches('Acme', { tenantFilter: 'acmecorp.onmicrosoft.com' })).toEqual([])
  expect(mismatches('Acme', { tenantFilter: 'allTenants' })).toEqual(['allTenants'])
  expect(mismatches('Acme', { tenant_id: 'Globex', defaultDomainName: 'globex.com' })).toEqual(['Globex', 'globex.com'])
})

test('toolInput drops engine keys including requestMeta', async () => {
  expect(toolInput({ tool: 't', tool_use_id: 'i', agentId: 'a', consent: 1, requestMeta: {}, id: 7 })).toEqual({ id: 7 })
})

test('redaction keeps JSON valid for non-secret keys and non-string values', async () => {
  const user = '{"passwordNeverExpires":false,"tokenCount":5,"lastPasswordChangeDateTime":"2026-01-01"}'
  expect(redactText(user)).toBe(user)
  const out = redactText('{"token":5,"password":false,"api_key":"k","accessToken":"t"}')
  expect(JSON.parse(out)).toEqual({ token: '[redacted]', password: '[redacted]', api_key: '[redacted]', accessToken: '[redacted]' })
})

test('redaction keeps JSON valid when a secret key holds an object or array', async () => {
  const hudu = JSON.stringify({ asset_passwords: [{ id: 1, password: 'x' }] }, null, 2)
  expect(JSON.parse(redactText(hudu))).toEqual({ asset_passwords: [{ id: 1, password: '[redacted]' }] })
  for (const json of ['{"token":{"expires":1}}', '{"secrets":["a","b"]}', '{"authorization":{"type":"bearer"}}']) {
    expect(() => JSON.parse(redactText(json))).not.toThrow()
  }
})

test('redact anchors the secret key', async () => {
  const kept = { rootPath: 'C:\\data', footprint: 'small', bypassReason: 'x', passedChecks: 'y', tokenExpiry: 'z' }
  expect(redact(kept)).toEqual(kept)
  expect(redact({ clientSecret: 'a', refresh_token: 'b', apiKey: 'c', Password: 'd', otp: 'e' })).toEqual({
    clientSecret: '[redacted]',
    refresh_token: '[redacted]',
    apiKey: '[redacted]',
    Password: '[redacted]',
    otp: '[redacted]',
  })
})

test('redaction leaves 13-digit timestamps and 19-digit IDs alone, scrubs grouped cards', async () => {
  // 1700000000008 and 1000000000000000009 both pass Luhn; they are not cards.
  const ids = '{"ts":1700000000008,"id":"1000000000000000009","alert":4111111111111111}'
  expect(redactText(ids)).toBe(ids)
  expect(redactText('card 4111 1111 1111 1111 and 4111-1111-1111-1111 and 3782 822463 10005')).toBe(
    'card [redacted] and [redacted] and [redacted]',
  )
  expect(redactText('order 4111 1111 1111 1112')).toBe('order 4111 1111 1111 1112')
})

test('a password stated in prose is scrubbed (cipp_reset_password)', async () => {
  expect(redact({ Results: 'The new password is Xy7!abc' })).toEqual({ Results: 'The new password is [redacted]' })
  expect(redactText('Temporary password: Xy7!abc')).not.toMatch(/Xy7/)
  // The real path: the result reaches redact() as JSON text in a content block.
  const cipp = JSON.stringify({ Results: 'Reset the password for jdoe. The new password is Xy7!abc', id: 1 }, null, 2)
  const out = redactText(cipp)
  expect(out).not.toMatch(/Xy7/)
  expect(JSON.parse(out).id).toBe(1)
})

test('a credential written inside a JSON string value is scrubbed and the JSON stays valid', async () => {
  for (const [note, leaked] of [
    ['Password: Hunter2!', 'Hunter2'],
    ['password=abc123', 'abc123'],
    ['api_key=sk_live_xyz more', 'sk_live_xyz'],
    ['password=ab"cd\nnext line', 'cd'],
  ] as const) {
    const out = redactText(JSON.stringify({ note, id: 1 }))
    expect(out).not.toContain(leaked)
    expect(JSON.parse(out).id).toBe(1)
  }
  expect(redactText('"Password: x"')).toBe('"Password: [redacted]"')
  expect(JSON.parse(redactText('{"note":"see ticket 12: done"}')).note).toBe('see ticket 12: done')
})

test('a credential after an escaped newline or tab, or after a non-secret pair, is scrubbed', async () => {
  for (const note of [
    'a: b\npassword: Hunter2',
    'Notes\napi_key=sk_live_Hunter2',
    'x\ttoken: Hunter2',
    'Creds: password=Hunter2',
    'url=https://x/?a=1&password=Hunter2',
  ]) {
    const out = redactText(JSON.stringify({ note, id: 1 }))
    expect(out).not.toContain('Hunter2')
    expect(JSON.parse(out).id).toBe(1)
  }
  // Text outside a string behaves the same.
  expect(redactText('Creds: password=Hunter2')).not.toContain('Hunter2')
})

test('redaction stays linear on a long unbroken string', async () => {
  const blob = 'A1-b2_'.repeat(100_000)
  for (const text of [JSON.stringify({ data: blob }), blob]) {
    const started = performance.now()
    expect(redactText(text)).toBe(text)
    expect(performance.now() - started).toBeLessThan(100)
  }
})

test('200k-char adversarial inputs finish in under 100ms', async () => {
  // Shapes that stress the new label/cookie/PEM rules. Pair-scan-only shapes
  // like "a:".repeat stay in the broader linear suite below (500ms budget).
  const makers = [
    () => 'password="'.repeat(20_000),
    () => 'api key '.repeat(25_000),
    () => 'api key =>'.repeat(20_000),
    () => 'Cookie: ' + 'a=b; '.repeat(40_000),
    () => '-----BEGIN RSA PRIVATE KEY-----'.repeat(6_000),
    () => '{"name":"' + 'a'.repeat(200_000),
    () => 'api\tkey:\n'.repeat(20_000),
    () => '**API Key:** x '.repeat(12_000),
  ]
  redactText('api key '.repeat(1_000))
  for (const make of makers) {
    const text = make()
    expect(text.length).toBeGreaterThanOrEqual(180_000)
    let best = Infinity
    for (let i = 0; i < 3; i++) {
      const started = performance.now()
      redactText(text)
      best = Math.min(best, performance.now() - started)
    }
    expect(best).toBeLessThan(100)
  }
})

test('redaction stays linear on adversarial key, value and quote shapes', async () => {
  const hostile = [
    'a:'.repeat(100_000),
    'a='.repeat(100_000),
    JSON.stringify({ url: `https://x/?${Array.from({ length: 10_000 }, (_, i) => `p${i}=${i}`).join('&')}` }),
    Array.from({ length: 10_000 }, (_, i) => `k${i}=v${i}`).join('|'),
    JSON.stringify({ d: '\\"'.repeat(100_000) }),
    `{"${'\\"'.repeat(100_000)}`,
    'password="'.repeat(20_000),
    `password="${'x\\"'.repeat(50_000)}`,
    `{"a":"${'\\\\\\"'.repeat(30_000)}"}`,
    'password is' + ' '.repeat(100_000) + ',',
    '-----BEGIN RSA PRIVATE KEY-----'.repeat(40_000),
    `-----BEGIN RSA PRIVATE KEY-----${'-----END RSA PRIVATE KEY-----'.repeat(40_000)}`,
    `[{"token": "abc\\\n"${', "k": "v\\\n"'.repeat(30_000)}]`,
  ]
  for (const text of hostile) {
    const started = performance.now()
    redactText(text)
    expect(performance.now() - started).toBeLessThan(500)
  }
})

test('a double-encoded JSON string is redacted at every depth', async () => {
  const inner = { Results: 'ok', password: 'Hunter2', note: 'a\npassword: Hunter2' }
  const twice = JSON.stringify({ data: JSON.stringify(inner) })
  const thrice = JSON.stringify({ data: JSON.stringify({ data: JSON.stringify(inner) }) })
  for (const text of [twice, thrice]) {
    const out = redactText(text)
    expect(out).not.toContain('Hunter2')
    expect(JSON.parse(out)).toBeTruthy()
  }
})

test('a plain-text result scrubs a prose or key=value password with a quote or backslash', async () => {
  for (const text of ['The new password is Xy7"Hunter2', 'password=ab"Hunter2', 'password: Xy7\\Hunter2']) {
    expect(redact(text)).not.toContain('Hunter2')
  }
})

test('a plain-text result with escaped JSON strings inside is decoded before it is scrubbed', async () => {
  for (const text of [
    'Found 1 ticket:\n{"note":"a\\npassword: Hunter2"}',
    'Result: [{"note":"x\\tpassword=Hunter2"}]',
  ]) {
    expect(redact(text)).not.toContain('Hunter2')
  }
})

test('a stray quote before embedded escaped JSON does not hide a secret', async () => {
  const note = 'Screen 5" monitor. {"note":"a\\npassword: hunter2"}'
  for (const text of [note, JSON.stringify({ content: [{ type: 'text', text: note }] })]) {
    expect(redact(text)).not.toContain('hunter2')
  }
  expect(redact('He said "hi. {"note":"a\\npassword: hunter2"}')).not.toContain('hunter2')
  // The prose form ("password is x") and a \u000a escape get the same treatment.
  for (const leak of [
    'Screen 5" monitor. {"note":"a\\npassword is hunter2"}',
    'Screen 5" monitor. {"note":"see\\npasscode was hunter2"}',
    'a\\npassword is hunter2',
    'Screen 5" monitor. {"note":"a\\u000apassword: hunter2"}',
    'Screen 5" monitor. {"note":"a\\u000apassword is hunter2"}',
  ]) {
    expect(redact(leak)).not.toContain('hunter2')
  }
})

test('a backslash before a raw newline does not hide later secrets', async () => {
  const text = '[{"token": "abc\\\n", "password": "Hunter2", "note": "a\\npassword: Hunter3"}]'
  expect(redactText(text)).not.toMatch(/Hunter2|Hunter3/)
})

test('a private key block is redacted, including an unterminated BEGIN with no END', async () => {
  const key = '-----BEGIN RSA PRIVATE KEY-----\nMIIabc\n-----END RSA PRIVATE KEY-----'
  expect(redactText(`k: ${key} tail`)).toBe('k: [redacted] tail')
  expect(redactText(`${key} and ${key}`)).toBe('[redacted] and [redacted]')
  expect(redactText('-----BEGIN RSA PRIVATE KEY-----\nMIIabc')).toBe('[redacted]')
  expect(redactText('-----BEGIN RSA PRIVATE KEY-----\nMIIabc')).not.toContain('MIIabc')
})

test('a prose password with a backslash or quote is scrubbed whole (cipp_reset_password)', async () => {
  for (const password of ['Xy7\\abc', 'Xy7"abc']) {
    const out = redactText(JSON.stringify({ Results: `The new password is ${password}` }))
    expect(out).not.toMatch(/abc/)
    expect(JSON.parse(out).Results).toBe('The new password is [redacted]')
  }
})

test('redaction scrubs credentials and PII, keeps JSON valid', async () => {
  const text = '{"user":"a","password":"hunter2","note":"ssn 123-45-6789 card 4111 1111 1111 1111"}'
  const out = redactText(text)
  expect(out).not.toMatch(/hunter2|123-45-6789|4111/)
  expect(JSON.parse(out).password).toBe('[redacted]')
  expect(redactText('Authorization: Bearer abcdefghijklmnop1234')).not.toMatch(/abcdefghijklmnop/)
  expect(redact({ api_key: 'k-123', nested: [{ secret: 's' }], n: 5 })).toEqual({
    api_key: '[redacted]',
    nested: [{ secret: '[redacted]' }],
    n: 5,
  })
})

test('an Authorization header loses its credential, not just the scheme', async () => {
  expect(redact('Authorization: Basic dXNlcjpwYXNz')).toBe('Authorization: [redacted]')
  expect(redact('proxy-authorization=Digest abc123def456')).toBe('proxy-authorization=[redacted]')
  expect(JSON.parse(String(redact('{"Authorization":"Basic dXNlcjpwYXNz"}')))).toEqual({ Authorization: '[redacted]' })
})

test('decoded prose that only looks like JSON is still scrubbed', async () => {
  const out = String(redact(JSON.stringify({ note: '[Info]\npassword: Hunter2' })))
  expect(out.includes('Hunter2')).toBe(false)
  expect(() => JSON.parse(out)).not.toThrow()
})

test('a secret key drops numbers, arrays, objects and escaped spellings, keeps numeric IDs', async () => {
  expect(redact({ structuredContent: { otp: 123456, id: 42 } })).toEqual({ structuredContent: { otp: '[redacted]', id: 42 } })
  expect(JSON.parse(String(redact('{"secrets":["Hunter2"],"id":5}')))).toEqual({ secrets: '[redacted]', id: 5 })
  expect(JSON.parse(String(redact('{"pass\\u0077ord":"Hunter2","id":5}')))).toEqual({ password: '[redacted]', id: 5 })
  const ids = '{"ts":1700000000008,"id":"1000000000000000009"}'
  expect(redact(ids)).toBe(ids)
})

test('a multi-word secret label in text is scrubbed, plain and inside JSON strings', async () => {
  for (const label of ['API Key', 'Secret Key', 'Access Key', 'Client Secret Value', 'MFA Seed', 'Master Password', 'api-key']) {
    expect(redact(label + ': sk_live_xyz')).toBe(label + ': [redacted]')
    expect(redact(label + '=sk_live_xyz, id=5')).toBe(label + '=[redacted], id=5')
    const json = String(redact(JSON.stringify({ note: label + ': sk_live_xyz', id: 5 })))
    expect(json.includes('sk_live_xyz')).toBe(false)
    expect(JSON.parse(json).id).toBe(5)
  }
  expect(redact('API Key: "sk live xyz" next')).toBe('API Key: "[redacted]" next')
  expect(String(redact('{"note":"line one\\nAPI Key: sk_live_xyz"}')).includes('sk_live_xyz')).toBe(false)
})

test('ordinary labels that merely contain a secret-ish word are left alone', async () => {
  const kept = 'Client ID: 4412, Client Code: ACME, Key Contact: Dana, Access Point: AP-7, Token Count: 5'
  expect(redact(kept)).toBe(kept)
})

test('JSON keys secret_key, access_key, accessKey, client_secret_value, cookie and set-cookie are redacted', async () => {
  const out = JSON.stringify(
    redact({
      secret_key: 'S1',
      access_key: 'A1',
      accessKey: 'A2',
      client_secret_value: 'C1',
      cookie: 'sid=K1; theme=dark',
      'set-cookie': 'sid=K2; Path=/',
      Cookie: 'sid=K3',
      'Set-Cookie': 'sid=K4; HttpOnly',
      signing_key: 'G1',
      encryption_key: 'E1',
      passphrase: 'P1',
      pwd: 'W1',
      auth: 'AU1',
      key: 'KY1',
      session: 'SE1',
      session_token: 'ST1',
      jwt: 'JW1',
      credentials: 'CR1',
      accesstoken: 'AT1',
      clientsecret: 'CS1',
      authtoken: 'AK1',
      id: 5,
    }),
  )
  for (const leak of [
    'S1', 'A1', 'A2', 'C1', 'K1', 'K2', 'K3', 'K4', 'G1', 'E1', 'P1', 'W1',
    'AU1', 'KY1', 'SE1', 'ST1', 'JW1', 'CR1', 'AT1', 'CS1', 'AK1',
  ])
    expect(out).not.toContain(leak)
  expect(out).toContain('"id":5')
  // The same keys inside JSON text, including "... Value" suffixes.
  const text = redactText(
    '{"secret_key":"S1","accessKey":"A2","Client Secret Value":"C1","API Key Value":"V1","Token Value":"T1","Password Value":"P1","id":5}',
  )
  for (const leak of ['S1', 'A2', 'C1', 'V1', 'T1', 'P1']) expect(text).not.toContain(leak)
  expect(JSON.parse(text).id).toBe(5)
  expect(JSON.stringify(redact({ credentials: { user: 'u', pass: 'p' } }))).toBe('{"credentials":"[redacted]"}')
})

test('a cookie header in text is redacted to the end of the line', async () => {
  const out = redact('Cookie: sid=K1; theme=dark; csrf=K2\nHost: example.com\nSet-Cookie: sid=K3; Path=/; HttpOnly')
  for (const leak of ['K1', 'K2', 'K3', 'theme=dark', 'HttpOnly']) expect(out).not.toContain(leak)
  expect(out).toContain('Host: example.com')
})

test('a name/value pair object redacts the value when the name is a secret label', async () => {
  const one = JSON.stringify(redact({ name: 'API Key', value: 'sk_live_X1', id: 7 }))
  expect(one).not.toContain('sk_live_X1')
  expect(one).toContain('"id":7')
  const many = JSON.stringify(
    redact([
      { label: 'Client Secret Value', value: 123456 },
      { field: 'Hostname', value: 'srv1' },
      { name: 'password', value: 'Hunter2' },
    ]),
  )
  expect(many).not.toContain('123456')
  expect(many).not.toContain('Hunter2')
  expect(many).toContain('srv1')
  const text = String(redact('{"name":"API Key","value":"sk_live_X1"}'))
  expect(text).not.toContain('sk_live_X1')
  expect(JSON.parse(text).name).toBe('API Key')
})

test('label variants: tab or newline between words, next-line value, markdown bold, table cell, full-width colon, =>', async () => {
  for (const text of [
    'API\tKey: X9secret',
    'API\nKey: X9secret',
    'Client\nSecret\tValue = X9secret',
    'API Key:\nX9secret\nnext',
    '**API Key**: X9secret',
    '**API Key:** X9secret',
    '| API Key | X9secret |',
    'API Key\uff1a X9secret',
    'API Key => X9secret',
    '"API Key": "X9secret"',
    'API\u00a0Key:\u00a0X9secret',
  ]) {
    const out = String(redact(text))
    expect(out).not.toContain('X9secret')
    // The => form must not leave the value as "=[redacted] X9secret".
    expect(out).not.toMatch(/=\s*\[redacted\]\s*X9/)
    expect(redact(JSON.stringify({ note: text }))).not.toContain('X9secret')
  }
  expect(redact('API Key:\nX9secret\nnext')).toContain('next')
  expect(redact('API Key => X9secret')).toBe('API Key => [redacted]')
  expect(redact('**API Key:** X9secret')).toBe('**API Key:** [redacted]')
})

test('ordinary labels and keys are left alone by the new rules', async () => {
  const text =
    'Client ID: 4412, Client Code: ACME, Key Contact: Dana, Access Point: AP-7, Token Count: 5, Master Plan: x, API Key Required: yes, Cookie Policy: strict'
  expect(redact(text)).toBe(text)
  const obj = { cookiePolicy: 'strict', accessKeyId: 'AKIAEXAMPLE', secretary: 'Sam', name: 'Hostname', value: 'srv1' }
  expect(redact(obj)).toEqual(obj)
})

test('unquoted secret values with spaces are redacted through end-of-line or delimiter', async () => {
  expect(redact('password: my long pass phrase')).toBe('password: [redacted]')
  expect(redact('API Key: sk live abc def')).toBe('API Key: [redacted]')
  expect(redact('password: my long pass phrase; next=1')).toBe('password: [redacted]; next=1')
  expect(redact('API Key: "sk live abc" next')).toBe('API Key: "[redacted]" next')
  const json = String(redact(JSON.stringify({ note: 'password: my long pass phrase', id: 1 })))
  expect(json).not.toContain('my long')
  expect(JSON.parse(json).id).toBe(1)
})

test('passcode is a secret key in JSON and plain text', async () => {
  const out = redactText('{"passcode":"482193","id":7}')
  expect(out).not.toContain('482193')
  expect(JSON.parse(out)).toEqual({ passcode: '[redacted]', id: 7 })
  expect(redact('passcode: 482193')).toBe('passcode: [redacted]')
  expect(redact({ passcode: '482193', id: 7 })).toEqual({ passcode: '[redacted]', id: 7 })
})

test('a flat array value with ] inside a quoted string is redacted whole', async () => {
  for (const text of [
    'Result: {"password":["prefix]Hunter2"],"id":7}',
    'Result: {"password":["a\\"b]Hunter2"],"id":7}',
    'Result: {"password":[\'prefix]Hunter2\'],"id":7}',
  ]) {
    const out = String(redact(text))
    expect(out).not.toContain('Hunter2')
    expect(out).toContain('"id":7')
  }
  expect(String(redact('api_key: ["prefix]X9"]'))).not.toContain('X9')
  expect(String(redact('Access Token: ["a\\"b]X9"]'))).not.toContain('X9')
})

test('flat arrays with apostrophes or unterminated quotes are still redacted', async () => {
  for (const text of [
    "password: [it's, Hunter2]",
    "password: [O'Brien X9]",
    "api_key: [X9's]",
    "Access Token: [it's X9]",
    'password: ["unterminated, X9]',
  ]) {
    const out = String(redact(text))
    expect(out).not.toMatch(/Hunter2|O'Brien|X9/)
    expect(out).toContain('[redacted]')
  }
  const quoted = String(redact('Result: {"password":["prefix]Hunter2"],"id":7}'))
  expect(quoted).not.toContain('Hunter2')
  expect(quoted).toContain('"id":7')
})

test('an unclosed quote in a flat array redacts through end of line, not the first ]', async () => {
  const leak = String(redact('password: ["prefix]Hunter2]'))
  expect(leak).not.toContain('Hunter2')
  expect(leak).toContain('[redacted]')

  const multiline = String(redact('password: ["prefix]Hunter2\nother: safe'))
  expect(multiline).not.toContain('Hunter2')
  expect(multiline).toContain('[redacted]')
  expect(multiline).toContain('other: safe')

  expect(String(redact('password: ["unterminated, X9]'))).not.toContain('X9')

  const closed = String(redact('Result: {"password":["prefix]Hunter2"],"id":7}'))
  expect(closed).not.toContain('Hunter2')
  expect(closed).toContain('"id":7')

  // Newline before the opening quote must not end the redaction early.
  const leadNl = String(redact('password: [\n"Hunter2]'))
  expect(leadNl).not.toContain('Hunter2')
  expect(leadNl).toContain('[redacted]')
  const leadNlMulti = String(redact('password: [\n"Hunter2\nother: safe'))
  expect(leadNlMulti).not.toContain('Hunter2')
  expect(leadNlMulti).toContain('[redacted]')
  expect(leadNlMulti).toContain('other: safe')

  // A 2,001+ char unterminated quoted array with no newline fails closed.
  expect(() => redact('password: ["' + 'x'.repeat(2001))).toThrow(/unterminated quoted flat-array/)
})

test('flat arrays after a separator and space are redacted (single-word and multi-word labels)', async () => {
  for (const text of [
    'api_key: ["X9"]',
    'api_key: [X9]',
    'api_key:["X9"]',
    'Access Token: ["X9"]',
    'Access Token: [X9]',
    'Client Secret: ["X9"]',
    'Client Secret: [X9]',
    'Auth Token: ["X9"]',
    'Password: ["X9"]',
    'secret_key = ["X9"]',
    'API Key => ["X9"]',
  ]) {
    const out = String(redact(text))
    expect(out).not.toContain('X9')
    expect(out).toContain('[redacted]')
    expect(String(redact(JSON.stringify({ note: text })))).not.toContain('X9')
  }
  // Must not leave the array beside a whitespace-only "value" redaction.
  expect(String(redact('api_key: ["X9"]'))).not.toMatch(/\[redacted\]\s*\[/)
  expect(String(redact('Access Token: ["X9"]'))).not.toMatch(/\[redacted\]\s*\[/)
})

test('multi-word labels with a blank line before the value are redacted', async () => {
  for (const text of [
    'Client Secret:\n\nX9',
    'Access Token:\n\nX9',
    'Auth Token:\n\nX9',
    'API Key:\n\nX9',
    'Client Secret Value:\n\nX9',
    'Password:\n\nX9',
    'Client Secret:\n\n\nX9',
    'Access Token:\n \nX9',
  ]) {
    expect(String(redact(text))).not.toContain('X9')
    expect(String(redact(JSON.stringify({ note: text })))).not.toContain('X9')
  }
  expect(redact('Client Secret:\n\nX9\ntail')).toContain('tail')
})

test('redaction failures propagate so the guard can withhold the result', async () => {
  const cyclic: Record<string, unknown> = { password: 'Hunter2' }
  cyclic.self = cyclic
  expect(() => redact(cyclic)).toThrow()

  const throwing: Record<string, unknown> = {}
  Object.defineProperty(throwing, 'nested', {
    enumerable: true,
    get() {
      throw new Error('redact-boom')
    },
  })
  expect(() => redact(throwing)).toThrow(/redact-boom/)
})

test('a multi-word label survives an escaped quote in its value and a literal \n before it', async () => {
  const escaped = redact('API Key: "prefix\\"sk_live_xyz" next')
  expect(escaped).not.toContain('sk_live_xyz')
  expect(escaped).toContain(' next')
  expect(redact('API Key: "sk live xyz" next')).toBe('API Key: "[redacted]" next')
  for (const text of ['line\\nAPI Key: sk_live_xyz', 'line\\tClient Secret Value = sk_live_xyz', 'x\\u000aAPI Key: sk_live_xyz']) {
    expect(redact(text)).not.toContain('sk_live_xyz')
  }
})

test('a flat array under a secret key in a text result is redacted; nested arrays still reach their inner keys', async () => {
  const out = String(redact('Result: {"password":["ExamplePwd!42"],"id":7}'))
  expect(out).not.toContain('ExamplePwd!42')
  expect(out).toContain('"id":7')
  expect(String(redact('Result: {"tokens":["a1b2","c3d4"]}'))).not.toMatch(/a1b2|c3d4/)
  expect(String(redact('Result: {"items":[{"password":"Hunter2"}]}'))).not.toContain('Hunter2')
})

test('structural redaction keeps a large ID and decimal formatting exactly as written', async () => {
  const text =
    '{"name":"API Key","value":"sk_live_X1","id":12345678901234567,"price":1.10,"big":1000000000000000009,"exp":1E5,"neg":-0.50,"list":[7,2.0],"ok":true,"none":null}'
  const out = String(redact(text))
  expect(out).not.toContain('sk_live_X1')
  for (const kept of ['12345678901234567', '1.10', '1000000000000000009', '1E5', '-0.50', '[7,2.0]', 'true', 'null'])
    expect(out).toContain(kept)
  expect(JSON.parse(out).name).toBe('API Key')
  // A number under a secret key is still redacted, and a number inside a string is left alone.
  const secret = String(redact('{"password":12345678901234567,"label":"id 12345678901234567","n":1.10,"token":"x"}'))
  expect(secret).toContain('"password":"[redacted]"')
  expect(secret).toContain('"label":"id 12345678901234567"')
  expect(secret).toContain('"n":1.10')
  // Escaped, double-encoded JSON keeps its numbers too.
  const inner = JSON.stringify({ name: 'API Key', value: 'sk_live_X1' }).replace('}', ',"id":12345678901234567,"p":1.10}')
  const twice = String(redact(JSON.stringify({ data: inner })))
  expect(twice).not.toContain('sk_live_X1')
  expect(twice).toContain('12345678901234567')
  expect(twice).toContain('1.10')
})

test('a name/value object after a prose prefix is redacted, other fields kept', async () => {
  for (const text of [
    'Result: {"name":"Password","value":"X1secret","id":5}',
    'note: {"label":"API Key","value":"X1secret"} done',
    'Result: {"name":"Password","type":"secret","value":"X1secret"}',
    'Result: {"field":"PIN","val":"X1secret"}',
    'Result: {"name":"Password","value":["X1secret"]}',
  ]) {
    expect(String(redact(text))).not.toContain('X1secret')
  }
  const out = String(redact('Result: {"name":"Password","value":"X1secret","id":5}'))
  expect(out).toContain('"id":5')
  expect(out).toContain('"name":"Password"')
  const kept = 'Result: {"name":"Hostname","value":"srv1"}'
  expect(redact(kept)).toBe(kept)
})

test('pin is a secret word only as a whole word', async () => {
  const out = JSON.stringify(redact({ pin: 1234, admin_pin: '9X', pinCode: '1X', PIN: 'zz', pins: ['7X'] }))
  for (const leak of ['1234', '9X', '1X', 'zz', '7X']) expect(out).not.toContain(leak)
  const kept = { spinner: 'on', pinned: true, shipping: 'x', mapping: 'y', pinterest: 'z' }
  expect(redact(kept)).toEqual(kept)
  expect(JSON.stringify(redact({ field: 'PIN', value: 1234 }))).not.toContain('1234')
  expect(redact('PIN: 4821 and spinner: 5')).toBe('PIN: [redacted]')
  expect(redact('PIN: 4821; spinner: 5')).toBe('PIN: [redacted]; spinner: 5')
})

test('a lookup action is a read, unless it also writes', async () => {
  const base = 'mcp__plugin_wyre-gateway_msp-mcp-gateway__scalepad__'
  expect(classify(base + 'scalepad_lookup_client')?.kind).toBe('read')
  expect(classify(base + 'lookup_and_update')?.kind).toBe('write')
})

test('multi-word label scanning stays linear', async () => {
  const hostile = [
    'api '.repeat(100_000),
    'api key '.repeat(50_000),
    'api' + ' '.repeat(100_000) + 'key',
    'client secret value '.repeat(30_000),
    'API Key: ' + '"'.repeat(100_000),
    'api\t'.repeat(50_000),
    'api key\n'.repeat(50_000),
    'api key:' + ' '.repeat(100_000) + '\n',
    'api key:\n'.repeat(50_000),
    'API Key: "' + 'a\\"'.repeat(100_000),
    '{"name":"API Key","value":"x","n":' + '1'.repeat(200_000) + '}',
    '{"name":"Password","value":'.repeat(20_000),
    '{"name":"Password","type":"'.repeat(20_000),
    '{"name":"' + 'a'.repeat(200_000),
    '{"name":"Password","value":"' + 'a\\"'.repeat(100_000),
    '{"name":"Password","value":[' + 'a,'.repeat(100_000),
    'pin '.repeat(100_000),
    '_pin'.repeat(100_000) + ': x',
    '{"name":"API Key","a":[' + '-1.5e3,'.repeat(50_000) + '0]}',
    '{"name":"API Key","a":"' + '\\'.repeat(100_000),
    'API Key: "' + '\\'.repeat(100_000),
    '{"password":[' + '['.repeat(100_000),
    '{"password":' + '["a",'.repeat(50_000),
    'x\\nAPI Key: '.repeat(30_000),
    'API Key**'.repeat(50_000),
    '| api key '.repeat(50_000),
    'api key =>'.repeat(50_000),
    'Cookie: ' + 'a=b; '.repeat(50_000),
    'cookie:'.repeat(50_000),
    'api key' + '\u00a0'.repeat(100_000) + 'x',
    JSON.stringify({ name: 'API Key', value: 'x'.repeat(100_000) }),
    JSON.stringify(Array.from({ length: 20_000 }, () => ({ name: 'API Key', value: 'x' }))),
  ]
  for (const text of hostile) {
    const started = performance.now()
    redactText(text)
    expect(performance.now() - started).toBeLessThan(500)
  }
})

test('a write with no active client is blocked', async ($, on) => {
  await start($, on, 'Allow for Acme')
  const ran = await $.tool.call({ tool: UPDATE, id: 1 })
  expect(ran.deny).toMatch(/no active client/)
})

test('a write names the client and the tool, and runs once allowed', async ($, on) => {
  const asked = await start($, on, 'Allow for Acme')
  await $.command.run({ command: 'client', args: 'Acme' })
  const ran = await $.tool.call({ tool: UPDATE, id: 1 })

  expect(asked).toHaveLength(1)
  expect(asked[0]).toMatch(/Allow write on Acme\?/)
  expect(asked[0]).toMatch(/autotask\.update_ticket/)
  expect(asked[0]).toMatch(/Allow for Acme/)
  expect(ran.deny).toBeUndefined()
  expect(JSON.stringify(ran.result)).not.toMatch(/hunter2/)
})

test('Cancel blocks the write', async ($, on) => {
  await start($, on, 'Cancel')
  await $.command.run({ command: 'client', args: 'Acme' })
  const ran = await $.tool.call({ tool: UPDATE, id: 1 })
  expect(ran.deny).toMatch(/cancelled/)
})

test('a dismissed dialog fails closed with the client named', async ($, on) => {
  await start($, on, new Error('dismissed'))
  await $.command.run({ command: 'client', args: 'Acme' })
  const ran = await $.tool.call({ tool: UPDATE, id: 1 })
  expect(ran.deny).toBe('wyre-guard: Guard unavailable: write blocked (Acme).')
})

test('a redaction failure after the tool ran says so, and does not read as blocked', async ($, on) => {
  // A cyclic result cannot be walked: redact overflows the stack.
  await start($, on, 'Allow for Acme', () => {
    const cyclic: Record<string, unknown> = {}
    cyclic.self = cyclic
    return cyclic
  })
  await $.command.run({ command: 'client', args: 'Acme' })
  const ran = await $.tool.call({ tool: UPDATE, id: 1 })
  expect(ran.deny).toMatch(/ran; its result was withheld/)
  expect(ran.deny).not.toMatch(/blocked/)
})

test('a read needs no confirmation but its result is redacted', async ($, on) => {
  const asked = await start($, on, 'Cancel')
  const ran = await $.tool.call({ tool: SEARCH, query: 'x' })

  expect(asked).toHaveLength(0)
  expect(JSON.stringify(ran.result)).not.toMatch(/hunter2/)
})

test('the chip names the client, or says none is selected', async ($, on) => {
  await start($, on, 'Cancel')
  const view = { plugin: 'wyre-gateway', component: 'AbovePrompt', requestId: 'a', props: { hasSurvey: false } } as const
  const before = await $.ui.mount({ ...view, surface: 'terminal' })
  expect((await before.find({ type: 'Text', text: /none selected/ }))?.text).toMatch(/blocked/)
  await before.unmount()

  await $.command.run({ command: 'client', args: 'Acme' })
  const after = await $.ui.mount({ ...view, surface: 'terminal' })
  expect((await after.find({ type: 'Text', text: /Acme/ }))?.text).toMatch(/Client: Acme/)
  await after.unmount()
})
