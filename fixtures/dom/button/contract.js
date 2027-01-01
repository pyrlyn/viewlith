// The rules of the DOM fixture that need no browser: which messages are accepted and where a point
// of the workbench lands inside the story. A classic script, because a module cannot be loaded in
// a sandboxed iframe without a CORS answer for the origin "null"; Node reads the same file in tests.
(() => {
  const VERSION = "1.0";
  // Larger than any message of this fixture, small enough that a broken story cannot flood the host.
  const MAX_MESSAGE_CHARS = 16_384;

  const text = (value) => typeof value === "string" && value.length > 0;
  const count = (value) => Number.isSafeInteger(value) && value >= 0;

  // What each side may send. A message with a missing, wrong or unknown field is refused as a whole.
  const HOST_MESSAGES = {
    hello: { sandboxed: (value) => value === true },
    "story.setArgs": {
      revision: count,
      label: (value) => typeof value === "string" && value.length <= 80,
      enabled: (value) => typeof value === "boolean",
    },
    close: {},
  };
  const STORY_MESSAGES = {
    "story.ready": { originOpaque: (value) => typeof value === "boolean", width: count, height: count },
    "args.applied": { revision: count },
    "input.seen": { kind: (value) => ["pointer", "keyboard"].includes(value), trusted: (value) => typeof value === "boolean" },
    "focus.changed": { focused: (value) => typeof value === "boolean" },
    action: { name: text, count },
    closed: {},
  };

  function refuse(code, message) {
    return { ok: false, code, message };
  }

  /** Checks one message against the messages a side may send and the session it belongs to. */
  function accept(message, allowed, session) {
    if (message === null || typeof message !== "object" || Array.isArray(message)) return refuse("malformed", "not an object");
    let size;
    try {
      size = JSON.stringify(message).length;
    } catch {
      return refuse("malformed", "not JSON");
    }
    if (size > MAX_MESSAGE_CHARS) return refuse("too-large", `${size} characters, at most ${MAX_MESSAGE_CHARS}`);
    const { v, type, sessionId, generation, ...fields } = message;
    if (v !== VERSION) return refuse("unsupported-version", `version ${v}, expected ${VERSION}`);
    if (!Object.hasOwn(allowed, type)) return refuse("unknown-type", String(type));
    if (!text(sessionId) || !count(generation)) return refuse("malformed", "no session or generation");
    if (sessionId !== session.sessionId) return refuse("wrong-session", String(sessionId));
    // A reload starts a new generation: what the old page still sends is not applied to the new one.
    if (generation !== session.generation) return refuse("stale-generation", `${generation}, current ${session.generation}`);
    const rules = allowed[type];
    for (const [name, rule] of Object.entries(rules)) {
      if (!Object.hasOwn(fields, name) || !rule(fields[name])) return refuse("invalid-field", `${type}.${name}`);
    }
    for (const name of Object.keys(fields)) {
      if (!Object.hasOwn(rules, name)) return refuse("unknown-field", `${type}.${name}`);
    }
    return { ok: true, message };
  }

  /** The largest rectangle with the story's proportions inside the area, centered. */
  function fit(area, logical) {
    const scale = Math.min(area.width / logical.width, area.height / logical.height);
    const width = logical.width * scale;
    const height = logical.height * scale;
    return { x: area.x + (area.width - width) / 2, y: area.y + (area.height - height) / 2, width, height, scale };
  }

  /** A point of the workbench in the story's own pixels; null outside the story, in a letterbox for example. */
  function toStory(point, shown) {
    const x = (point.x - shown.x) / shown.scale;
    const y = (point.y - shown.y) / shown.scale;
    const inside = point.x >= shown.x && point.y >= shown.y && point.x < shown.x + shown.width && point.y < shown.y + shown.height;
    return inside ? { x, y } : null;
  }

  globalThis.ViewlithFixture = { VERSION, MAX_MESSAGE_CHARS, HOST_MESSAGES, STORY_MESSAGES, accept, fit, toStory };
})();
