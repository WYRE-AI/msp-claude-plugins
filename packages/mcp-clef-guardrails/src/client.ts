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

function requireFiniteNumber(value: unknown, field: string): number {
  if (typeof value !== "number" || !Number.isFinite(value)) {
    throw new TypeError(`evaluateToolCall(): ${field} must be a finite number`);
  }
  return value;
}

function requireUnitInterval(value: unknown, field: string): number {
  const n = requireFiniteNumber(value, field);
  if (n < 0 || n > 1) {
    throw new TypeError(`evaluateToolCall(): ${field} must be in [0, 1]`);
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
  throw new TypeError(`evaluateToolCall(): missing ${field} ${key}`);
}

function requireProbabilities(
  value: unknown,
  field: string,
): Readonly<Record<string, number>> | undefined {
  if (value == null) {
    return undefined;
  }
  if (typeof value !== "object" || Array.isArray(value)) {
    throw new TypeError(`evaluateToolCall(): ${field}.probabilities must be an object`);
  }
  const out: Record<string, number> = {};
  for (const [key, nested] of Object.entries(value as Record<string, unknown>)) {
    out[key] = requireUnitInterval(nested, `${field}.probabilities.${key}`);
  }
  return out;
}

function requireChoice<T extends string>(
  value: unknown,
  field: string,
): { choice: T; confidence: number; probabilities?: Readonly<Record<string, number>> } {
  if (!value || typeof value !== "object") {
    throw new TypeError(`evaluateToolCall(): missing ${field} answer`);
  }
  const rec = value as { choice?: unknown; confidence?: unknown; probabilities?: unknown };
  if (typeof rec.choice !== "string") {
    throw new TypeError(`evaluateToolCall(): ${field}.choice must be a string`);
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
    throw new TypeError(`evaluateToolCall(): ${field}.score must be in [0, 3]`);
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
      "evaluateToolCall(): missing Cloudflare API token (pass apiToken, or set CLOUDFLARE_API_TOKEN)",
    );
  }
  return token;
}

function readAccountId(explicit?: string): string {
  const accountId = explicit ?? envVar("CLOUDFLARE_ACCOUNT_ID") ?? "";
  if (!accountId) {
    throw new Error(
      "evaluateToolCall(): missing Cloudflare account id (pass accountId, or set CLOUDFLARE_ACCOUNT_ID)",
    );
  }
  return accountId;
}

/** Collapse Cloudflare error payloads into a short, safe message for callers. */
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
  return message.replace(/\s+/g, " ").slice(0, 200);
}

function unwrapWorkersAiBody(body: unknown): SystemOneResponse {
  if (!body || typeof body !== "object") {
    throw new TypeError("evaluateToolCall(): Workers AI response was not an object");
  }
  const root = body as Record<string, unknown>;
  const payload =
    root.result && typeof root.result === "object"
      ? (root.result as Record<string, unknown>)
      : root;

  if (root.success === false) {
    throw new Error(
      `evaluateToolCall(): ${safeApiErrorDetail(root.errors, "Workers AI request failed")}`,
    );
  }

  if (!payload.answers || typeof payload.answers !== "object") {
    throw new TypeError("evaluateToolCall(): Workers AI response missing answers");
  }

  const model =
    typeof payload.model === "string" && payload.model.length > 0
      ? payload.model
      : CLEF_MODEL;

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
      "createClefClient(): no fetch implementation available; pass fetch in config or polyfill global fetch",
    );
  }
  const baseUrl = (config.baseUrl ?? "https://api.cloudflare.com/client/v4").replace(/\/$/, "");

  return {
    async systemOne(request) {
      const model = request.model ?? defaultModel;
      const url = `${baseUrl}/accounts/${encodeURIComponent(accountId)}/ai/run/${modelId}`;
      const hasAbort = typeof AbortController !== "undefined";
      const controller = hasAbort ? new AbortController() : undefined;
      const timer = setTimeout(() => controller?.abort(), timeout);
      try {
        const response = await fetchImpl(url, {
          method: "POST",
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

        const text = await response.text();
        let parsed: unknown;
        try {
          parsed = text ? JSON.parse(text) : {};
        } catch {
          throw new Error(
            `evaluateToolCall(): Workers AI returned non-JSON (${response.status})`,
          );
        }

        if (!response.ok) {
          const unwrapped =
            parsed && typeof parsed === "object" ? (parsed as Record<string, unknown>) : {};
          const detail = safeApiErrorDetail(unwrapped.errors, response.statusText);
          throw new Error(
            `evaluateToolCall(): Workers AI HTTP ${response.status}${detail ? `: ${detail}` : ""}`,
          );
        }

        return unwrapWorkersAiBody(parsed);
      } finally {
        clearTimeout(timer);
      }
    },
  };
}

/**
 * Ask Clef the fleet TOOL_CALL_QUESTIONS and compose the hard-gated decision in code.
 * Library only — callers (Conduit, *-mcp) own wiring and enforcement.
 *
 * Throws `TypeError` when System One answers are missing or out of range (field name in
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
