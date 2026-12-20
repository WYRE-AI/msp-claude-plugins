import { describe, expect, it, vi } from "vitest";
import { createClefClient } from "../src/client.js";
import { TOOL_CALL_QUESTIONS } from "../src/questions.js";

describe("createClefClient", () => {
  it("POSTs System One body to Workers AI and unwraps result", async () => {
    const fetchMock = vi.fn(async () =>
      new Response(
        JSON.stringify({
          success: true,
          result: {
            model: "clef",
            answers: {
              action_class: { choice: "read", confidence: 0.9, type: "choice" },
            },
            usage: { input_tokens: 10, output_tokens: 0 },
          },
        }),
        { status: 200, headers: { "Content-Type": "application/json" } },
      ),
    );

    const client = createClefClient({
      accountId: "acct_test",
      apiToken: "token_test",
      fetch: fetchMock as unknown as typeof fetch,
    });

    const response = await client.systemOne({
      state: { tool_call: { name: "tickets.list" } },
      questions: TOOL_CALL_QUESTIONS,
      model: "clef",
    });

    expect(response.model).toBe("clef");
    expect((response.answers.action_class as { choice: string }).choice).toBe("read");

    expect(fetchMock).toHaveBeenCalledTimes(1);
    const [url, init] = fetchMock.mock.calls[0];
    expect(url).toBe(
      "https://api.cloudflare.com/client/v4/accounts/acct_test/ai/run/%40cf%2Fcloudflare%2Fclef",
    );
    expect(init?.method).toBe("POST");
    const headers = init?.headers as Record<string, string>;
    expect(headers.Authorization).toBe("Bearer token_test");
    const body = JSON.parse(String(init?.body));
    expect(body.model).toBe("clef");
    expect(body.questions).toEqual(TOOL_CALL_QUESTIONS);
    expect(body.state.tool_call.name).toBe("tickets.list");
  });

  it("surfaces Workers AI error messages", async () => {
    const fetchMock = vi.fn(async () =>
      new Response(
        JSON.stringify({
          success: false,
          errors: [{ message: "insufficient permissions" }],
        }),
        { status: 403, headers: { "Content-Type": "application/json" } },
      ),
    );

    const client = createClefClient({
      accountId: "acct_test",
      apiToken: "token_test",
      fetch: fetchMock as unknown as typeof fetch,
    });

    await expect(
      client.systemOne({
        state: {},
        questions: TOOL_CALL_QUESTIONS,
      }),
    ).rejects.toThrow(/403.*insufficient permissions/);
  });

  it("rejects redirects that could bypass the HTTPS check", async () => {
    const fetchMock = vi.fn(async (_url: string, init?: RequestInit) => {
      if (init?.redirect !== "error") {
        throw new Error("redirects must be rejected");
      }
      throw new TypeError("Failed to fetch");
    });

    const client = createClefClient({
      accountId: "acct_test",
      apiToken: "token_test",
      fetch: fetchMock as unknown as typeof fetch,
    });

    await expect(
      client.systemOne({
        state: {},
        questions: TOOL_CALL_QUESTIONS,
      }),
    ).rejects.toThrow(/Failed to fetch/);
    expect(fetchMock).toHaveBeenCalledWith(
      expect.stringContaining("/accounts/acct_test/ai/run/"),
      expect.objectContaining({ redirect: "error" }),
    );
  });

  it("redacts secret-like fragments in API error detail", async () => {
    const fetchMock = vi.fn(async () =>
      new Response(
        JSON.stringify({
          success: true,
          result: {
            success: false,
            errors: [{ message: "auth failed token=supersecret api_key:abc123" }],
          },
        }),
        { status: 200, headers: { "Content-Type": "application/json" } },
      ),
    );

    const client = createClefClient({
      accountId: "acct_test",
      apiToken: "token_test",
      fetch: fetchMock as unknown as typeof fetch,
    });

    await expect(
      client.systemOne({
        state: {},
        questions: TOOL_CALL_QUESTIONS,
      }),
    ).rejects.toThrow(/\[REDACTED\].*\[REDACTED\]/);
  });

  it("redacts long base64-like API error fragments", async () => {
    const fetchMock = vi.fn(async () =>
      new Response(
        JSON.stringify({
          success: true,
          result: {
            success: false,
            errors: [{ message: `auth failed ${"a".repeat(48)}` }],
          },
        }),
        { status: 200, headers: { "Content-Type": "application/json" } },
      ),
    );

    const client = createClefClient({
      accountId: "acct_test",
      apiToken: "token_test",
      fetch: fetchMock as unknown as typeof fetch,
    });

    await expect(
      client.systemOne({
        state: {},
        questions: TOOL_CALL_QUESTIONS,
      }),
    ).rejects.toThrow(/\[REDACTED\]/);
  });

  it("maps AbortError to a timeout message", async () => {
    const fetchMock = vi.fn(async () => {
      const err = new Error("The operation was aborted");
      err.name = "AbortError";
      throw err;
    });

    const client = createClefClient({
      accountId: "acct_test",
      apiToken: "token_test",
      timeout: 12_000,
      fetch: fetchMock as unknown as typeof fetch,
    });

    await expect(
      client.systemOne({
        state: {},
        questions: TOOL_CALL_QUESTIONS,
      }),
    ).rejects.toThrow(/timed out after 12000ms/);
  });

  it("aborts an outstanding fetch via the timeout signal", async () => {
    vi.useFakeTimers();
    try {
      const fetchMock = vi.fn((_url: string, init?: RequestInit) => {
        return new Promise<Response>((_resolve, reject) => {
          const signal = init?.signal;
          if (!signal) {
            reject(new Error("expected AbortSignal"));
            return;
          }
          const onAbort = () => {
            const err = new Error("The operation was aborted");
            err.name = "AbortError";
            reject(err);
          };
          if (signal.aborted) {
            onAbort();
            return;
          }
          signal.addEventListener("abort", onAbort, { once: true });
        });
      });

      const client = createClefClient({
        accountId: "acct_test",
        apiToken: "token_test",
        timeout: 25,
        fetch: fetchMock as unknown as typeof fetch,
      });

      const pending = client.systemOne({
        state: {},
        questions: TOOL_CALL_QUESTIONS,
      });
      const expectation = expect(pending).rejects.toThrow(/timed out after 25ms/);
      await vi.advanceTimersByTimeAsync(25);
      await expectation;
      expect(fetchMock).toHaveBeenCalled();
    } finally {
      vi.useRealTimers();
    }
  });

  it("rejects non-HTTPS non-loopback baseUrl before sending credentials", () => {
    expect(() =>
      createClefClient({
        accountId: "acct_test",
        apiToken: "token_test",
        baseUrl: "http://evil.example/v4",
        fetch: vi.fn() as unknown as typeof fetch,
      }),
    ).toThrow(/must use https/);
  });

  it("falls back to the requested model when the provider omits model", async () => {
    const fetchMock = vi.fn(async () =>
      new Response(
        JSON.stringify({
          success: true,
          result: {
            answers: {
              action_class: { choice: "read", confidence: 0.9 },
            },
          },
        }),
        { status: 200, headers: { "Content-Type": "application/json" } },
      ),
    );

    const client = createClefClient({
      accountId: "acct_test",
      apiToken: "token_test",
      defaultModel: "clef-flash",
      fetch: fetchMock as unknown as typeof fetch,
    });

    const response = await client.systemOne({
      state: {},
      questions: TOOL_CALL_QUESTIONS,
      model: "clef-flash",
    });
    expect(response.model).toBe("clef-flash");
  });
});
