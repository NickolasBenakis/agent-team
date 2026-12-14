---
name: break-it
description: Adversarially attack a running feature to find the bugs a happy-path test misses - hostile and malformed input, boundaries, races and double-submits, broken networks, permission abuse, state and navigation tricks. Use when QA-ing a feature, when asked to "try to break it", stress-test, or find gaps, after the happy path already works.
---

# Break It

Happy-path tests prove a feature can work. This skill finds where it doesn't.
Run it against the real, running app, not by reading code: reading code finds
what the author thought of; poking the app finds what they didn't.

## Before you start

- Get a running local instance (staging only if the human named it) and a
  throwaway test account (two, for permission checks). Never production,
  never real user data, never real emails, payments or webhooks.
- Write a one-line charter: "Attack <feature> to find <risk>." Time-box it
  (30-60 min). Log every probe and result as you go.

## Attack list

Work through each area that applies. For each probe: what you did, what you
expected, what happened.

**1. Input**
- Empty, whitespace-only, very long (10k+ chars), and maximum-size values.
- Unicode: emoji, RTL text, zero-width characters, combining marks, `NULL`.
- Wrong types: text in number fields, negative numbers, `0`, `-0`, decimals,
  `1e309`, dates like Feb 30 or year 9999, timezone edges.
- Markup and injection as data: `<script>`, `"><img src=x onerror=...>`,
  `' OR 1=1 --`, `{{7*7}}`, `../../etc/passwd`. Expect them stored and shown
  as inert text.
- Files: wrong extension, renamed binary, 0 bytes, huge, many at once.

**2. Boundaries and limits**
- Exactly at, one below and one above every limit (length, count, price,
  quota, pagination size). Off-by-one bugs live here.
- First and last item; zero items; one item; thousands of items.

**3. Timing and concurrency**
- Double-click every submit button; press Enter twice; submit, then submit
  again after a back-navigation.
- The same action in two tabs at once (edit the same record, buy the last
  item, accept the same invite).
- Slow network (devtools throttling): does the UI show progress, block
  re-submits, and recover?
- Let a session expire mid-flow, then continue.

**4. Network and failure**
- Go offline mid-request; kill the backend; return a 500, a timeout, and
  malformed JSON. Is there an error state, and can the user retry without
  losing input?
- Refresh in the middle of a multi-step flow. Is state lost, duplicated, or
  corrupted?

**5. Permissions and identity**
- As user B, open user A's resource by changing the ID in the URL or the
  request (IDOR).
- Call the API directly for actions the UI hides (disabled buttons, admin
  routes, other tenants' data).
- Logged out, with an expired token, with a token for a deleted account.

**6. State and navigation**
- Back, forward, refresh and deep-link into every step of a flow.
- Open the same flow in two tabs and finish it in one.
- Do things out of order (skip a step via URL, revisit a completed step).

**7. Environment**
- Phone width, landscape, 200% zoom, keyboard only, screen reader labels.
- Dark mode, a slow CPU, and a browser with storage/cookies blocked.

## Severity

- **blocker**: data loss or corruption, security or privacy hole, money or
  access wrong, the core flow unusable.
- **major**: a common path broken or misleading, no recovery from an error.
- **minor**: an edge case broken with an easy workaround.
- **polish**: cosmetic, wording, small inconsistency.

## Output

For each finding: severity, title, steps to reproduce, expected, actual,
evidence (screenshot, log, request/response with secrets redacted), and the
owner hint. Promote every blocker and major to an automated regression test
where a seam exists. List what you did not try, so the gap is visible.
