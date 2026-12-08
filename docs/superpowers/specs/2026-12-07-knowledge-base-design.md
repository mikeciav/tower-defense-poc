# Knowledge Base — Design

**Date:** 2026-12-07
**Status:** Draft, awaiting review

## Intent

The project owner is a backend (Java) engineer with no game or mobile development experience. As Claude builds the game, the owner wants a knowledge base of the concepts being used, to read **afterwards** to learn them and to look things up. It is a retrospective learning resource, not part of code review.

It must read as if the owner wrote it, because that makes it easier for them to absorb. A global "voice" skill captures the owner's writing style for this and other projects.

## Goals

- A GitHub Wiki on `mikeciav/tower-defense-poc` covering game-dev, Godot and mobile/tooling concepts used in this project.
- It works both ways:
  - **Course:** the sidebar lists chapters in order of complexity, so it can be read top to bottom.
  - **Reference:** pages link to each other, so you can jump to any concept.
- Pages written in the owner's voice, via a global voice skill.
- Pages are written or updated as part of each new feature, while the reasons behind decisions are fresh.
- Backfill pages for what already exists: the hello world scaffold.
- All of this work is tracked as stories on the project board (https://github.com/users/mikeciav/projects/1).

## Non-goals

- Reviewing wiki pages through pull requests. Wiki edits go live directly; the owner reads them later.
- Replacing the Godot docs. Pages explain the concept and how this project uses it, and link out for exhaustive reference.
- A docs website (GitHub Pages, MkDocs). Not now.

## Anti-goals

- **Any of the owner's writing samples becoming public.** The voice skill holds only a description of style plus newly invented examples. It never holds excerpts, code or identifying details (names of people, organizations, products or projects) from the owner's personal writing samples. It lives outside the (public) repo.
- Pages that are walls of jargon or that assume game-dev knowledge the owner doesn't have yet.
- Plural pronouns ("we", "us", "our") in pages. The owner is a solo developer.

## Approaches considered (for when pages get written)

1. **With each feature (chosen).** Every feature story gets an acceptance criterion: "Wiki updated with any new concepts". The why and the gotchas are clearest at that moment, and the wiki stays current.
2. **Batch after each milestone.** This gives a more polished ordering, but pages lag the code and small decisions are hard to reconstruct.
3. **Notes per story, pages per milestone.** This has the most detail but double the overhead and tracking.

The owner chose 1.

## Components

### 1. Global voice skill (private)

- **Location:** `~/.claude/skills/write-like-mike/SKILL.md`. It's personal and available in every project, and never committed to any repo.
- **When it applies:** documentation and long-form written explanations the owner will read: wiki pages, guides, READMEs, design write-ups. It does not apply to chat replies, commit messages or code comments. *(Claude's call: chat replies have their own conventions, and the owner's style is a docs style.)*
- **Contents:**
  - A description of the owner's style: structure, voice, teaching habits, typographic habits. Derived from samples the owner pasted into the conversation, which are not stored anywhere else.
  - Invented example passages on neutral topics, showing the style.
  - Explicit rules: no plural pronouns; "you" addresses the reader; state recommendations directly with the reason attached; don't copy typos.
- **Privacy gate:** the owner reads the finished skill before it is saved. Before showing it, Claude checks the draft against the samples in the conversation for verbatim phrases and identifying details. The term list used for that check is never written to disk.

### 2. Knowledge-base project skill (public, in repo)

- **Location:** `.claude/skills/knowledge-base/SKILL.md`, committed. It contains nothing personal.
- **Purpose:** the rules for writing and maintaining this wiki. It uses the voice skill for all prose.
- **Wiki mechanics:** the wiki is the git repo `https://github.com/mikeciav/tower-defense-poc.wiki.git`. Claude clones it into the session scratchpad, edits Markdown, and commits and pushes. Pushed changes are live.
- **Structure:**
  - `Home.md`: what the knowledge base is, how to read it (in order or by jumping around), and a link to the first chapter.
  - `_Sidebar.md`: the single source of reading order. Pages are grouped into parts and listed by complexity inside each part. Order lives **only** here, never in page names, so a new, simpler concept can be slotted in without renaming pages or breaking links.
  - One page per concept, with a title-style name (e.g. `Scenes-and-Nodes.md`).
- **Page template:**
  1. **What it is.** A plain-language intro, comparing to familiar backend/Java ideas where it helps.
  2. **How this project uses it.** The concrete usage, with permalinks to code pinned to a commit SHA (`https://github.com/mikeciav/tower-defense-poc/blob/<sha>/<path>#L<a>-L<b>`) so examples always match the explanation.
  3. **Gotchas.** Pitfalls hit or avoided, with the reason.
  4. **Related.** Links to other wiki pages, plus at most a couple of external docs links.
- **Updating:** when a feature changes something a page describes, update that page (including its permalinks) rather than adding a duplicate. When adding a page, place it in `_Sidebar.md` by complexity, and add "Related" links both ways.

### 3. Process hook

- Add a repo `CLAUDE.md` stating that every feature story must include the acceptance criterion "Wiki updated with any new concepts", and that Claude uses the knowledge-base skill to satisfy it before closing the story.
- New feature stories created on the board include that criterion.

### 4. Backfill: hello world scaffold

Initial pages, grouped by part. Final titles and order are decided in the backfill story.

| Part | Candidate pages |
|---|---|
| Godot basics | What a game engine is (and Godot); Godot projects and `project.godot`; Scenes and nodes; GDScript basics; UI Controls and layout (anchors, containers, `mouse_filter`) |
| Input | Input events, touch vs mouse, and touch emulation (why a tap counts once) |
| Screens | Resolution, stretch modes, aspect, and orientation; Renderers (why Compatibility) |
| Testing | Headless Godot and SceneTree test scripts; why the test runner checks output and uses a timeout |
| Mobile | Exporting to Android (export templates, APKs, signing and keystores); Deploying with adb (USB debugging, Android users and Work profiles) |

## Constraints

- **The first wiki page must be created in the GitHub web UI.** The `.wiki.git` repo does not exist until a first page is saved there (verified: currently "Repository not found"). This is a one-time owner action: on the repo's **Wiki** tab, click **Create the first page** and save it with any content. Claude overwrites `Home.md` afterwards.
- The repo is public, so the wiki is public. Only the project skill and wiki pages are public; the voice skill is not.
- Wiki pushes bypass branch protection by design (non-goal: PR review of pages).

## Stories (board)

1. **Create the global voice skill.** Acceptance: the owner approves the content; no verbatim sample text or identifying details; saved in `~/.claude/skills/`.
2. **Create the knowledge-base project skill and process hook.** Acceptance: skill and `CLAUDE.md` merged via PR; the wiki is initialized with `Home` and `_Sidebar`.
3. **Backfill wiki pages for the hello world scaffold.** Acceptance: pages from the table above are live, ordered in the sidebar, cross-linked, with commit-pinned permalinks that resolve.

## Execution notes

- **Story 1 runs in the same Claude session where the owner pasted the writing samples.** The samples exist only there, and the owner is present for the approval gate. Stories 2 and 3 start only after the voice skill is approved and saved.
- **Claude may update the board and push to the wiki without asking**, per the owner's standing rule that all work is tracked as stories, and because wiki review is a non-goal. If the wiki repo doesn't exist yet, Claude stops and asks the owner to do the one-time first-page step (see Constraints).
- **Missing voice skill.** The project skill names `write-like-mike` and tells Claude to use it for all wiki prose. If it isn't available (another machine, CI), Claude stops and tells the owner rather than writing in a generic style. The skill's name appearing in the public repo is fine; its contents never do. *(Claude's call)*
- **Permalinks** pin to commit SHAs that are on `origin/main`, never to unmerged branches. After each wiki push, Claude checks every permalink on the changed pages with an HTTP request and fixes any that don't return 200. This check is a session step, not committed tooling. *(Claude's call)*
- **Backfill scope.** Every candidate in the table is used by the current scaffold. Drop a candidate if it turns out not to be, and add any concept the table missed. It stays one story unless it grows past about 15 pages. *(Claude's call)*
- **The repo `CLAUDE.md` is new and minimal:** the wiki acceptance criterion plus the board-tracking rule. Personal details (such as the phone's Work profile) stay in Claude's private memory, not the public repo. *(Claude's call)*

## Left to the builder

- Exact page titles, part names and their order.
- The skill names, if a better one fits than `write-like-mike` / `knowledge-base`.
- How much Java/backend comparison each page uses.
