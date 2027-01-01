import assert from "node:assert/strict";
import test from "node:test";
import "./contract.js";

const { HOST_MESSAGES, STORY_MESSAGES, MAX_MESSAGE_CHARS, accept, fit, toStory } = globalThis.ViewlithFixture;
const session = { sessionId: "s1", generation: 2 };
const envelope = { v: "1.0", sessionId: "s1", generation: 2 };
const args = { ...envelope, type: "story.setArgs", revision: 1, label: "Save", enabled: true };
const code = (message, allowed = HOST_MESSAGES) => accept(message, allowed, session).code;

test("a complete message of this session is accepted", () => {
  assert.deepEqual(accept(args, HOST_MESSAGES, session), { ok: true, message: args });
  assert.equal(accept({ ...envelope, type: "close" }, HOST_MESSAGES, session).ok, true);
  const seen = { ...envelope, type: "input.seen", kind: "keyboard", trusted: false };
  assert.equal(accept(seen, STORY_MESSAGES, session).ok, true);
});

test("a message of another session, generation or version is refused", () => {
  assert.equal(code({ ...args, sessionId: "s2" }), "wrong-session");
  assert.equal(code({ ...args, generation: 1 }), "stale-generation");
  assert.equal(code({ ...args, v: "2.0" }), "unsupported-version");
});

test("a message without a session or a generation belongs to nobody, whoever asks", () => {
  // The story takes the session from the first message, so "both are missing" must not count as equal.
  const { sessionId, generation, ...anonymous } = args;
  assert.equal(accept(anonymous, HOST_MESSAGES, { sessionId: undefined, generation: undefined }).code, "malformed");
  assert.equal(accept({ ...anonymous, sessionId }, HOST_MESSAGES, { sessionId, generation: undefined }).code, "malformed");
  assert.equal(accept({ ...anonymous, generation }, HOST_MESSAGES, { sessionId: undefined, generation }).code, "malformed");
});

test("a side may send only its own messages", () => {
  assert.equal(code({ ...envelope, type: "action", name: "press", count: 1 }), "unknown-type");
  assert.equal(code(args, STORY_MESSAGES), "unknown-type");
  // Names every object inherits are not message types.
  assert.equal(code({ ...envelope, type: "constructor" }), "unknown-type");
});

test("a missing, wrong or unknown field refuses the whole message", () => {
  const { enabled, ...incomplete } = args;
  assert.equal(enabled, true);
  assert.equal(code(incomplete), "invalid-field");
  assert.equal(code({ ...args, enabled: "yes" }), "invalid-field");
  assert.equal(code({ ...args, revision: -1 }), "invalid-field");
  assert.equal(code({ ...args, label: "x".repeat(81) }), "invalid-field");
  assert.equal(code({ ...args, html: "<b>" }), "unknown-field");
});

test("what is not a message, or is too large, is refused", () => {
  const loop = { ...args };
  loop.self = loop;
  for (const broken of [null, undefined, "close", 7, [args], loop]) assert.equal(code(broken), "malformed");
  assert.equal(code({ ...args, label: "x".repeat(MAX_MESSAGE_CHARS) }), "too-large");
});

test("a story is scaled into the area and centered", () => {
  assert.deepEqual(fit({ x: 10, y: 20, width: 800, height: 300 }, { width: 200, height: 100 }), {
    x: 110, y: 20, width: 600, height: 300, scale: 3,
  });
  assert.equal(fit({ x: 0, y: 0, width: 100, height: 100 }, { width: 200, height: 100 }).scale, 0.5);
});

test("a point maps back to the story, and the letterbox belongs to nobody", () => {
  const shown = fit({ x: 10, y: 20, width: 800, height: 300 }, { width: 200, height: 100 });
  assert.deepEqual(toStory({ x: 110, y: 20 }, shown), { x: 0, y: 0 });
  assert.deepEqual(toStory({ x: 410, y: 170 }, shown), { x: 100, y: 50 });
  assert.equal(toStory({ x: 109, y: 100 }, shown), null);
  // The far edge is the first pixel outside.
  assert.equal(toStory({ x: 710, y: 100 }, shown), null);
  assert.equal(toStory({ x: 400, y: 320 }, shown), null);
});
