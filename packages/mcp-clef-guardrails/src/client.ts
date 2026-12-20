import { decide } from "./decide.js";
import {
  CLEF_MODEL,
  CLEF_MODEL_ID,
  TOOL_CALL_QUESTIONS,
  type Question,
} from "./questions.js";
import { redactGuardState } from "./redact.js";
import type {
  ActionClass,
  AdvisoryNextAction,
  DecideOptions,
  Decision,
  GuardState,
  ToolCallAnswers,
} from "./types.js";

export type SystemOneRequest = {
  state: unknown;
  questions: Readonly<Record<string, Question>> | typeof TOOL_CALL_QUESTIONS;
  model?: string;
};

export type SystemOneResponse = {
  model: string;
  answers: Record<string, unknown>;
};

/** Minimal client surface used by `evaluateToolCall` (injectable in tests). */
export type ClefClient = {
  systemOne(request: SystemOneRequest): Promise<SystemOneResponse>;
};

export type ClefClientConfig = {
  /** Cloudflare account id. Defaults to `CLOUDFLARE_ACCOUNT_ID`. */
  accountId?: string;
  /** API token with Workers AI Read. Defaults to `CLOUDFLARE_API_TOKEN` or `CLOUDFLARE_AUTH_TOKEN`. */
  apiToken?: string;
  /** Body model selector: `clef` or `clef-flash`. Defaults to `CLEF_MODEL`. */
  defaultModel?: string;
  /** Workers AI model path. Defaults to `CLEF_MODEL_ID` (`@cf/cloudflare/clef`). */
  modelId?: string;
  /** Request timeout in ms. Defaults to 60_000. */
  timeout?: number;
  /** Override fetch (tests). */
  fetch?: typeof fetch;
  /** Override API base. Defaults to Cloudflare client v4. */
  baseUrl?: string;
};

export type EvaluateToolCallOptions = DecideOptions & {
  /** Injected client (tests). When omitted, constructs a Workers AI REST client from env/config. */
  client?: ClefClient;
  apiToken?: string;
  accountId?: string;
  /** Defaults to `clef`. */
  model?: string;
  /** Defaults to `@cf/cloudflare/clef`. */
  modelId?: string;
  timeout?: number;
  clientConfig?: ClefClientConfig;
};

export type EvaluateToolCallResult = {
  answers: ToolCallAnswers;
  decision: Decision;
  model: string;
  /** Redacted copy of the state that is safe to log. */
  logState: GuardState;
};

/**
 * Thrown when System One answers do not satisfy the guardrail validation rules.
 */
export class ValidationError extends TypeError {
  constructor(message: string) {
    super(message);
    this.name = "ValidationError";
  }
}

function requireFiniteNumber(value: unknown, field: string): number {
  if (typeof value !== "number" || !Number.isFinite(value)) {
    throw new ValidationError(`evaluateToolCall(): ${field} must be a finite number`);
  }
  return value;
}

function requireUnitInterval(value: unknown, field: string): number {
  const n = requireFiniteNumber(value, field);
  if (n < 0 || n > 1) {
    throw new ValidationError(`evaluateToolCall(): ${field} must be in [0, 1]`);
  }
  return n;
}

function unwrapNumericField(value: unknown, field: string, key: "noul" | "score"): unknown {
  if (typeof value === "number") {
    return value;
  }
  if (value && typeof value === "object") {
    return (value as Record<string, unknown>)[key];
  }
  throw new ValidationError(
    `evaluateToolCall(): ${field} is missing a numeric ${key} value (got ${typeof value})`,
  );
}

function requireProbabilities(
  value: unknown,
  field: string,
): Readonly<Record<string, number>> | undefined {
  if (value == null) {
    return undefined;
  }
  if (typeof value !== "object" || Array.isArray(value)) {
    throw new ValidationError(
      `evaluateToolCall(): ${field}.probabilities must be an object`,
    );
  }
  const out: Record<string, number> = {};
  for (const [key, nested] of Object.entries(value as Record<string, unknown>)) {
    if (typeof nested !== "number") {
      throw new ValidationError(
        `evaluateToolCall(): ${field}.probabilities.${key} must be a number`,
      );
    }
    out[key] = requireUnitInterval(nested, `${field}.probabilities.${key}`);
  }
  return out;
}

function requireChoice<T extends string>(
  value: unknown,
  field: string,
): { choice: T; confidence: number; probabilities?: Readonly<Record<string, number>> } {
  if (!value || typeof value !== "object") {
    throw new ValidationError(`evaluateToolCall(): missing ${field} answer`);
  }
  const rec = value as { choice?: unknown; confidence?: unknown; probabilities?: unknown };
  if (typeof rec.choice !== "string") {
    throw new ValidationError(`evaluateToolCall(): ${field}.choice must be a string`);
  }
  return {
    choice: rec.choice as T,
    confidence: requireUnitInterval(rec.confidence, `${field}.confidence`),
    probabilities: requireProbabilities(rec.probabilities, field),
  };
}

function requireNoul(value: unknown, field: string): number {
  return requireUnitInterval(unwrapNumericField(value, field, "noul"), `${field}.noul`);
}

function requireScore(value: unknown, field: string): number {
  const n = requireFiniteNumber(unwrapNumericField(value, field, "score"), `${field}.score`);
  if (n < 0 || n > 3) {
    throw new ValidationError(`evaluateToolCall(): ${field}.score must be in [0, 3]`);
  }
  return n;
}

/** Map a Clef System One answers object onto `ToolCallAnswers`. */
export function answersFromSystemOne(answers: Record<string, unknown>): ToolCallAnswers {
  return {
    action_class: requireChoice<ActionClass>(answers.action_class, "action_class"),
    in_role_allowlist: requireNoul(answers.in_role_allowlist, "in_role_allowlist"),
    hits_deny_policy: requireNoul(answers.hits_deny_policy, "hits_deny_policy"),
    exposes_secrets: requireNoul(answers.exposes_secrets, "exposes_secrets"),
    matches_user_intent: requireNoul(answers.matches_user_intent, "matches_user_intent"),
    looks_like_injection: requireNoul(answers.looks_like_injection, "looks_like_injection"),
    blast_radius: requireScore(answers.blast_radius, "blast_radius"),
    next_action: requireChoice<AdvisoryNextAction>(answers.next_action, "next_action"),
  };
}

function envVar(name: string): string | undefined {
  // Prefer explicit options; process.env is Node-only (absent in Workers).
  if (typeof process === "undefined" || !process.env) {
    return undefined;
  }
  const value = process.env[name];
  return value && value.length > 0 ? value : undefined;
}

function readApiToken(explicit?: string): string {
  const token =
    explicit ?? envVar("CLOUDFLARE_API_TOKEN") ?? envVar("CLOUDFLARE_AUTH_TOKEN") ?? "";
  if (!token) {
    throw new Error(
      "createClefClient(): missing Cloudflare API token — on Workers pass apiToken (or options.apiToken / clientConfig to evaluateToolCall); on Node set CLOUDFLARE_API_TOKEN",
    );
  }
  return token;
}

function readAccountId(explicit?: string): string {
  const accountId = explicit ?? envVar("CLOUDFLARE_ACCOUNT_ID") ?? "";
  if (!accountId) {
    throw new Error(
      "createClefClient(): missing Cloudflare account id — on Workers pass accountId (or options.accountId / clientConfig to evaluateToolCall); on Node set CLOUDFLARE_ACCOUNT_ID",
    );
  }
  return accountId;
}

/**
 * Collapse Cloudflare error payloads into a short, safe message for callers.
 * Provider text may include user/provider content; we redact common secret
 * patterns, normalize whitespace, and truncate.
 */
function safeApiErrorDetail(errors: unknown, fallback: string): string {
  const list = Array.isArray(errors) ? errors : [];
  const message =
    list
      .map((e) =>
        e && typeof e === "object" && "message" in e
          ? String((e as { message: unknown }).message)
          : "",
      )
      .filter(Boolean)
      .join("; ") || fallback;
  const sanitized = message.replace(
    /\b(?:token|api[_-]?key|password|secret|authorization|bearer)[:=]\S+/gi,
    "[REDACTED]",
  );
  const base64Like = sanitized.replace(/[A-Za-z0-9+/]{40,}={0,2}/g, "[REDACTED]");
  return base64Like.replace(/\s+/g, " ").slice(0, 200);
}

function isAbortLike(err: unknown): boolean {
  const name =
    err && typeof err === "object" && "name" in err
      ? String((err as { name: unknown }).name)
      : "";
  const code =
    err && typeof err === "object" && "code" in err
      ? String((err as { code: unknown }).code)
      : "";
  return /abort/i.test(name) || code === "ABORT_ERR";
}

function assertHttpsBaseUrl(baseUrl: string): void {
  let parsed: URL;
  try {
    parsed = new URL(baseUrl);
  } catch {
    throw new Error(`createClefClient(): invalid baseUrl (${baseUrl})`);
  }
  if (parsed.protocol === "https:") {
    return;
  }
  const loopback =
    parsed.protocol === "http:" &&
    (parsed.hostname === "localhost" ||
      parsed.hostname === "127.0.0.1" ||
      parsed.hostname === "[::1]" ||
      parsed.hostname === "::1");
  if (!loopback) {
    throw new Error(
      "createClefClient(): baseUrl must use https: (http: allowed only for localhost/loopback tests)",
    );
  }
}

function unwrapWorkersAiBody(
  body: unknown,
  requestedModel: string,
): SystemOneResponse {
  if (!body || typeof body !== "object") {
    throw new TypeError("ClefClient.systemOne(): Workers AI response was not an object");
  }
  const root = body as Record<string, unknown>;
  const payload =
    root.result && typeof root.result === "object"
      ? (root.result as Record<string, unknown>)
      : root;

  const rootFailed = root.success === false;
  const payloadFailed = payload.success === false;
  if (rootFailed || payloadFailed) {
    const errors = rootFailed ? root.errors : payload.errors;
    throw new Error(
      `ClefClient.systemOne(): ${safeApiErrorDetail(errors, "Workers AI request failed")}`,
    );
  }

  if (!payload.answers || typeof payload.answers !== "object") {
    throw new TypeError("ClefClient.systemOne(): Workers AI response missing answers");
  }

  // Prefer provider-reported model; fall back to the request selector (not a hard-coded default).
  const model =
    typeof payload.model === "string" && payload.model.length > 0
      ? payload.model
      : requestedModel;

  return {
    model,
    answers: payload.answers as Record<string, unknown>,
  };
}

/** Workers AI REST client that speaks the System One request shape used by Clef. */
export function createClefClient(config: ClefClientConfig = {}): ClefClient {
  const accountId = readAccountId(config.accountId);
  const apiToken = readApiToken(config.apiToken);
  const modelId = config.modelId ?? CLEF_MODEL_ID;
  const defaultModel = config.defaultModel ?? CLEF_MODEL;
  const timeout = config.timeout ?? 60_000;
  const globalFetch =
    typeof globalThis.fetch === "function" ? globalThis.fetch : undefined;
  const fetchImpl = config.fetch ?? globalFetch;
  if (!fetchImpl) {
    throw new Error(
      "createClefClient(): no fetch implementation available; pass fetch in config (or clientConfig.fetch / options.client) or polyfill global fetch (Node >=18 / undici / node-fetch)",
    );
  }
  const baseUrl = (config.baseUrl ?? "https://api.cloudflare.com/client/v4").replace(/\/$/, "");
  assertHttpsBaseUrl(baseUrl);

  return {
    async systemOne(request) {
      const model = request.model ?? defaultModel;
      const url = `${baseUrl}/accounts/${encodeURIComponent(accountId)}/ai/run/${encodeURIComponent(modelId)}`;
      const timeoutMs = timeout > 0 ? timeout : 0;
      // Prefer AbortController when available; otherwise Promise.race still rejects
      // after timeoutMs (underlying fetch may continue in the background).
      const AbortCtl = globalThis.AbortController;
      const hasAbort = timeoutMs > 0 && typeof AbortCtl === "function";
      const controller = hasAbort ? new AbortCtl() : undefined;
      let rejectSoftTimeout: (() => void) | undefined;
      const timer: ReturnType<typeof setTimeout> | undefined =
        timeoutMs > 0
          ? setTimeout(() => {
              controller?.abort();
              rejectSoftTimeout?.();
            }, timeoutMs)
          : undefined;
      try {
        const work = (async () => {
          const response = await fetchImpl(url, {
            method: "POST",
            // Fail closed on redirects so a 307/308 to http: cannot resend guard state.
            redirect: "error",
            headers: {
              Authorization: `Bearer ${apiToken}`,
              "Content-Type": "application/json",
            },
            body: JSON.stringify({
              model,
              state: request.state,
              questions: request.questions,
            }),
            ...(controller ? { signal: controller.signal } : {}),
          });
          // Body reads can also reject on abort after headers arrive.
          const text = await response.text();
          return { response, text };
        })();

        let response: Response;
        let text: string;
        try {
          const result =
            timeoutMs > 0 && !controller
              ? await Promise.race([
                  work,
                  new Promise<never>((_, reject) => {
                    rejectSoftTimeout = () =>
                      reject(
                        new Error(
                          `ClefClient.systemOne(): Workers AI request timed out after ${timeoutMs}ms`,
                        ),
                      );
                  }),
                ])
              : await work;
          response = result.response;
          text = result.text;
        } catch (err) {
          if (err instanceof Error && /timed out after \d+ms/.test(err.message)) {
            throw err;
          }
          if (isAbortLike(err)) {
            throw new Error(
              `ClefClient.systemOne(): Workers AI request timed out after ${timeoutMs}ms`,
              { cause: err },
            );
          }
          throw err;
        }

        let parsed: unknown;
        try {
          parsed = text ? JSON.parse(text) : {};
        } catch {
          throw new Error(
            `ClefClient.systemOne(): Workers AI returned non-JSON (${response.status})`,
          );
        }

        if (!response.ok) {
          const unwrapped =
            parsed && typeof parsed === "object" ? (parsed as Record<string, unknown>) : {};
          const detail = safeApiErrorDetail(unwrapped.errors, response.statusText);
          throw new Error(
            `ClefClient.systemOne(): Workers AI HTTP ${response.status}${detail ? `: ${detail}` : ""}`,
          );
        }

        return unwrapWorkersAiBody(parsed, model);
      } finally {
        if (timer !== undefined) {
          clearTimeout(timer);
        }
      }
    },
  };
}

/**
 * Ask Clef the fleet TOOL_CALL_QUESTIONS and compose the hard-gated decision in code.
 * Library only — callers (Conduit, *-mcp) own wiring and enforcement.
 *
 * When `options.client` is omitted, builds a Workers AI REST client via
 * `createClefClient`. Pass `accountId`/`apiToken` (or `clientConfig`) explicitly
 * on Workers and other non-Node hosts where `process.env` is unavailable; Node
 * can rely on `CLOUDFLARE_ACCOUNT_ID` + `CLOUDFLARE_API_TOKEN`.
 *
 * Throws `ValidationError` when System One answers are missing or out of range (field name in
 * the message). Throws `Error` for missing credentials, network/HTTP failures, or
 * malformed Workers AI envelopes.
 */
export async function evaluateToolCall(
  state: GuardState,
  options: EvaluateToolCallOptions = {},
): Promise<EvaluateToolCallResult> {
  const model = options.model ?? options.clientConfig?.defaultModel ?? CLEF_MODEL;
  const client =
    options.client ??
    createClefClient({
      ...options.clientConfig,
      apiToken: options.apiToken ?? options.clientConfig?.apiToken,
      accountId: options.accountId ?? options.clientConfig?.accountId,
      defaultModel: model,
      modelId: options.modelId ?? options.clientConfig?.modelId,
      timeout: options.timeout ?? options.clientConfig?.timeout,
    });

  const response = await client.systemOne({
    state,
    questions: TOOL_CALL_QUESTIONS,
    model,
  });

  const answers = answersFromSystemOne(response.answers);
  const decision = decide(answers, { strictEveryWrite: options.strictEveryWrite });

  return {
    answers,
    decision,
    model: response.model,
    logState: redactGuardState(state),
  };
}
