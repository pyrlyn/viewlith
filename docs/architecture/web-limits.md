---
title: Limits of the Web
tags:
  - viewlith
  - architecture
---

# Limits of the Web

What a browser does not let the Web workbench do, and what follows from it. The rules are those of
the web platform. None of them has been tried with Viewlith yet; what has to be tried is marked.

| Limit | Consequence |
|---|---|
| A page cannot start a program or read a folder by path | No builds and no native engines without a broker on a computer. A folder picked in the browser is a handle for that page, not a path a compiler could use |
| A page cannot take a picture of an iframe or of itself | No screenshot and no baseline of a DOM story from the page. Only a driver outside the page, such as a test runner, can take one. Screen sharing asks the user each time and shows more than the story |
| Events a script creates are not real input (`isTrusted` is false) | They do not move focus with Tab, type text or open native menus. Replaying input in a test needs a driver outside the page. A person who uses the iframe directly gives real input |
| A sandboxed iframe without `allow-same-origin` has the opaque origin `null` | The workbench cannot read the story's document, which is wanted. Everything goes through messages, and a story has no cookies or local storage |
| `allow-scripts` together with `allow-same-origin` on the workbench's own origin lets a story remove its sandbox | The two are never combined for a story that is served from the origin of the workbench |
| Module scripts and fonts of an opaque origin need a CORS answer | A dev server of the project has to send one, or the story is served from an origin of its own. **To be tried with a real project in P4** |
| Some frameworks need storage or a real origin to start | Such a story needs its own origin instead of the opaque one. **To be tried in P4** |
| A page from `https` may reach only trustworthy addresses, and browsers ask before a public page reaches the local network | A hosted workbench does not simply connect to a broker on the same computer. **To be tried in each browser before pairing is promised** |
| The browser keeps some keys, such as closing a tab, for itself | The shell cannot offer the same shortcuts as on the desktop, and a story cannot receive them |
| A background tab is slowed down | Timings taken while the tab is hidden do not count |

## The DOM fixture

`fixtures/dom/button` is the smallest form of this: one button of the browser in an iframe with
`sandbox="allow-scripts"`, and a page that checks it.

```bash
node --test fixtures/dom/button/contract.test.mjs   # the message and coordinate rules, no browser
python3 -m http.server --bind 127.0.0.1 --directory fixtures/dom/button 8000
```

Then open `http://127.0.0.1:8000/`, click the button, reach it with Tab, press Enter or Space and
close the story. Each line of the list turns to `pass` or `FAIL`; `waiting` means not tried yet.
The [roadmap](../roadmap.md#p0-evidence) says which of this has run.
