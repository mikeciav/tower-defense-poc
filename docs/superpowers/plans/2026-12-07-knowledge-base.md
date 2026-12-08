# Knowledge Base Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A private voice skill, a public knowledge-base skill plus `CLAUDE.md` hook, and a GitHub Wiki backfilled with the concepts behind the hello world scaffold.

**Architecture:** Task 1 writes `~/.claude/skills/write-like-mike/SKILL.md` from the owner's personal writing samples, which exist only in the executing session. Task 2 commits `.claude/skills/knowledge-base/SKILL.md` and `CLAUDE.md`, and initializes the wiki (`Home`, `_Sidebar`). Task 3 writes concept pages into the wiki git repo and pushes them live. The checks are shell commands run in-session, not committed tooling.

**Tech Stack:** Claude Code skills (Markdown + YAML frontmatter), GitHub Wiki (git + Markdown), `gh`, `curl`.

**Spec:** `docs/superpowers/specs/2026-12-07-knowledge-base-design.md`

## Global Constraints

- The voice skill lives at `~/.claude/skills/write-like-mike/SKILL.md` and is never committed to any repo. Its content never appears in this plan, the spec, the repo, the wiki, issues or PRs.
- The voice skill holds no verbatim text, code or identifying details (names of people, organizations, products or projects) from the owner's personal writing samples. It contains a style description plus invented examples on neutral topics only.
- The owner reads and approves the voice skill's full text before it is saved.
- The voice skill applies to docs and long-form explanations (wiki pages, guides, READMEs, design write-ups), not to chat replies, commit messages or code comments.
- No plural pronouns ("we", "us", "our") in voice-skill output; "you" addresses the reader.
- Wiki repo: `https://github.com/mikeciav/tower-defense-poc.wiki.git`, cloned into the session scratchpad. Pushes go live, with no PR.
- `_Sidebar.md` is the only place reading order lives; page names never contain numbers.
- Page template: **What it is** → **How this project uses it** → **Gotchas** → **Related**.
- Permalinks have the form `https://github.com/mikeciav/tower-defense-poc/blob/<sha>/<path>#L<a>-L<b>`, with `<sha>` reachable from `origin/main`.
- Every feature story includes the acceptance criterion "Wiki updated with any new concepts".
- No `Co-Authored-By` or Claude attribution in commits or PRs (owner's global instruction). Never merge PRs.

## Review Focus

1. **A phrase or identifying detail from the samples leaks into the voice skill.** Expected: none. Pinned in Task 1 Step 2 (verbatim n-gram check against the samples, plus an identifier check).
2. **A wiki page missing from `_Sidebar.md`, or a sidebar link to a missing page.** Expected: every page reachable, no dead sidebar links. Pinned in Task 3 Step 4.
3. **A permalink pinned to a SHA not on `origin/main`, or line anchors past the end of the file.** Expected: every permalink returns 200 and points at real lines. Pinned in Task 3 Step 4.
4. **Plural pronouns in wiki prose.** Expected: none outside code blocks. Pinned in Task 3 Step 4.
5. **Internal wiki links that don't match a page file name.** Expected: every `[text](Page-Name)` resolves to `Page-Name.md`. Pinned in Task 3 Step 4.

## Board Tracking

Before Task 1, create one story per task under a parent "Knowledge base" story on https://github.com/users/mikeciav/projects/1, each with acceptance criteria copied from the spec's **Stories** section. Status: **In progress** when a task starts, **Done** when it's complete. Commits reference `Refs #N`.

---

### Task 1: Global voice skill (private)

**Files:**
- Create: `~/.claude/skills/write-like-mike/SKILL.md` (outside the repo)

**Interfaces:**
- Produces: skill name `write-like-mike`, which Tasks 2 and 3 invoke for all wiki prose.

- [ ] **Step 1: Draft the skill in the scratchpad**

Write `<scratchpad>/write-like-mike.SKILL.md` with frontmatter `name: write-like-mike` and a `description` that triggers on writing docs, guides, wiki pages, READMEs and long-form explanations for the owner. Sections:
- When to use / not use
- Structure
- Voice (no plural pronouns; recommendations as direct statements with the reason)
- Teaching habits
- Typography (spaced hyphen as a dash, "info", colon before code blocks, inline code comments)
- 2–3 invented example passages on neutral topics (not tower defense, not the samples' subjects)
- A pre-publish checklist

Derive the style from the playback the owner approved in the session.

- [ ] **Step 2: Privacy check (must find nothing)**

In-session only, never written to disk: split each pasted sample into 5-word sequences and search the draft for any of them; also search the draft for every proper noun and identifier that appears in the samples. Expected: zero hits. Fix and re-run until it's clean.

- [ ] **Step 3: Owner approval gate**

Show the owner the full draft in chat. Expected: an explicit approval. Apply any edits, then re-run Step 2.

- [ ] **Step 4: Save and verify it loads**

Copy the draft to `~/.claude/skills/write-like-mike/SKILL.md` and delete the scratchpad copy.
Run: `head -4 ~/.claude/skills/write-like-mike/SKILL.md; git -C ~/code/tower-defense-poc status --short`
Expected: the frontmatter shows `name: write-like-mike`, and the repo has no new files. The skill appears in the session's skill list (it may need a new session).

---

### Task 2: Knowledge-base project skill, CLAUDE.md, wiki init

**Files:**
- Create: `.claude/skills/knowledge-base/SKILL.md`
- Create: `CLAUDE.md`
- Wiki: `Home.md`, `_Sidebar.md`

**Interfaces:**
- Consumes: `write-like-mike` (Task 1).
- Produces: the page rules Task 3 follows; a wiki clone at `<scratchpad>/wiki` with `Home.md` and `_Sidebar.md` live.

- [ ] **Step 1: Check the wiki exists**

Run: `git ls-remote https://github.com/mikeciav/tower-defense-poc.wiki.git`
Expected: a ref list. If you get "Repository not found", stop and ask the owner to create the first page on the Wiki tab, then re-run.

- [ ] **Step 2: Write `.claude/skills/knowledge-base/SKILL.md`**

Frontmatter: `name: knowledge-base`, with a description that triggers on finishing a feature story, or when asked to write or update wiki or knowledge-base pages. Body, taken from the spec's Component 2 and Execution notes:
- The clone/edit/push workflow
- `Home`/`_Sidebar` roles
- Parts, with ordering by complexity
- Page naming (`Title-Case-Hyphenated.md`, no numbers)
- The page template
- The permalink rule (SHA on `origin/main`)
- The update-don't-duplicate rule and two-way Related links
- "Invoke `write-like-mike` for all prose; if it is unavailable, stop and tell the owner"
- The verification commands from Task 3 Step 4, as a checklist

No personal details.

- [ ] **Step 3: Write `CLAUDE.md`**

Content:
- Every feature story on project 1 includes "Wiki updated with any new concepts", satisfied via the `knowledge-base` skill before the story closes.
- All work is tracked as stories on https://github.com/users/mikeciav/projects/1 (In progress / Done), with `Refs #N` in commits.
- Claude never merges PRs.

- [ ] **Step 4: Initialize the wiki**

Clone the wiki into `<scratchpad>/wiki`. Write `Home.md` (what the knowledge base is, how to read it in order or by jumping around, and a link to the first chapter) and `_Sidebar.md` (the part headings from the spec's backfill table, with no pages yet). Use the voice skill. Remove the owner's placeholder page if it isn't `Home.md`. Commit and push.
Run: `curl -s -o /dev/null -w '%{http_code}\n' https://github.com/mikeciav/tower-defense-poc/wiki`
Expected: `200`, and the page shows the new Home text.

- [ ] **Step 5: Commit and PR**

```bash
git add .claude/skills/knowledge-base/SKILL.md CLAUDE.md docs/superpowers/plans/2026-12-07-knowledge-base.md
git commit -m "Add knowledge-base skill and CLAUDE.md"
```
Push `knowledge-base` and open a PR to `main` that includes the spec and plan. Don't merge it.

---

### Task 3: Backfill wiki pages for the hello world scaffold

**Files:**
- Wiki: one `.md` per concept, plus `_Sidebar.md` and `Home.md` updates

**Interfaces:**
- Consumes: the `knowledge-base` rules (Task 2), `write-like-mike` (Task 1), and the wiki clone (Task 2).

- [ ] **Step 1: Pick the SHA and the final page list**

`SHA=$(git rev-parse origin/main)`. Confirm each candidate in the spec's backfill table is used by code at `$SHA`; drop any that aren't and add any that are missing. If the result is over 15 pages, split the story and tell the owner.

- [ ] **Step 2: Write the pages**

Use the template, in the voice skill, with permalinks at `$SHA`. Include the session's real gotchas:
- Touch plus emulated mouse double count
- Labels swallowing taps (`mouse_filter`)
- Godot exits 0 on parse errors
- A crashed test never quits, so the runner needs a timeout
- A missing icon blocks export
- `adb install` installs into every Android user, including a Work profile
- One-click deploy needs `force_system_user`

- [ ] **Step 3: Order and link**

Add every page to `_Sidebar.md` under its part, simplest first. Add two-way Related links. Link the first chapter from `Home.md`.

- [ ] **Step 4: Verify (all must pass before pushing)**

Run from `<scratchpad>/wiki`:
```bash
# 2. Sidebar ↔ pages
for f in *.md; do n=${f%.md}; case $n in Home|_Sidebar) continue;; esac; grep -q "($n)" _Sidebar.md || echo "NOT IN SIDEBAR: $n"; done
grep -o '([A-Za-z0-9-]*)' _Sidebar.md | tr -d '()' | while read n; do [ -f "$n.md" ] || echo "DEAD SIDEBAR LINK: $n"; done
# 5. Internal links
grep -oh '](\([A-Z][A-Za-z0-9-]*\))' *.md | sed 's/](\(.*\))/\1/' | sort -u | while read n; do [ -f "$n.md" ] || echo "DEAD LINK: $n"; done
# 4. Plural pronouns outside code fences
for f in *.md; do awk '/^```/{c=!c;next} !c' "$f" | grep -inwE 'we|us|our|ours|ourselves' | sed "s|^|$f:|"; done
# 3. Permalinks
grep -oh 'https://github.com/mikeciav/tower-defense-poc/blob/[^) ]*' *.md | sort -u | while read u; do p=${u%%#*}; c=$(curl -s -o /dev/null -w '%{http_code}' "$p"); [ "$c" = 200 ] || echo "BAD $c $u"; done
```
Also, for each permalink, check that `#L<b>` ≤ the file's line count at `$SHA` (`git show $SHA:<path> | wc -l`).
Expected: no output from any check.

- [ ] **Step 5: Push and confirm**

Commit and push the wiki. Then:
Run: `curl -s -o /dev/null -w '%{http_code}\n' https://github.com/mikeciav/tower-defense-poc/wiki/<First-Page>`
Expected: `200`. Close the story with the list of pages.
