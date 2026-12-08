---
name: knowledge-base
description: Write and maintain this project's GitHub Wiki knowledge base, which explains the game-dev, Godot and mobile concepts the game uses. Use when finishing any feature story (every feature story requires "Wiki updated with any new concepts"), or when asked to write, update, reorganize or fix wiki or knowledge-base pages.
---

# Knowledge base (GitHub Wiki)

The wiki teaches the project owner, a backend developer new to game and mobile development, the concepts behind this game. It's read afterwards, both as a course (in sidebar order, simplest first) and as a reference (jumping between linked pages).

## Voice

**Invoke the `write-like-mike` skill for all wiki prose.** If that skill isn't available (another machine, CI), stop and tell the owner. Don't fall back to a generic style.

## Privacy

The wiki and repo are public. **Never include personal details about the owner's devices, accounts or machine** (for example, which phone they use or how it's set up). Explain device behavior in general terms ("on phones that have a Work profile..."), never as something that happened to the owner.

## Workflow

1. Clone the wiki into the session scratchpad:
   `git clone https://github.com/mikeciav/tower-defense-poc.wiki.git <scratchpad>/wiki` (the default branch is `master`).
2. Decide which concepts the feature introduced or changed. **Update existing pages rather than duplicating them**; add a page only for a genuinely new concept.
3. Write or edit pages (template below), then update `_Sidebar.md` and the Related links.
4. Run every check in **Verify** and fix whatever they print.
5. Commit and push. Pushes go live immediately; there is no PR for wiki pages.
6. In the feature story, note which pages were added or updated.

## Structure

- **`Home.md`:** what the knowledge base is, how to read it (in order or by jumping around), and a link to the first chapter.
- **`_Sidebar.md`:** the **only** place reading order lives. Pages are grouped under part headings, simplest first within each part, and parts are ordered simplest first too. When a new concept is simpler than existing ones, insert it where it belongs.
- **Page files:** `Title-Case-Hyphenated.md`, named after the concept. **Never put numbers or order in a page name**, so reordering never breaks links.
- **Internal links:** `[Link text](Page-Name)`, with no `.md` and no wiki URL prefix.

## Page template

```markdown
# <Concept name>

<One or two sentences: what this page covers and why it matters for this game.>

## What it is
<Plain-language explanation. Compare to familiar backend/Java ideas where that helps.>

## How this project uses it
<Concrete usage, with permalinks to the code (see Permalinks).>

## Gotchas
<Pitfalls hit or avoided in this project, each with the reason. Omit the section if there are none.>

## Related
- [Other page](Other-Page) - one line on how it connects
- <At most two external links, e.g. the Godot docs page.>
```

## Permalinks

- Always pin to a commit SHA that is on `origin/main`: `https://github.com/mikeciav/tower-defense-poc/blob/<sha>/<path>#L<a>-L<b>`. Never link to a branch name, and never to an unmerged commit (it may disappear).
- When a feature changes code that a page links to, update that page's permalinks to the new SHA and line numbers.

## Related links

- They are always two-way: if page A lists B under Related, B lists A.

## Verify (run from `<scratchpad>/wiki`; every check must print nothing)

```bash
# Every page is in the sidebar
for f in *.md; do n=${f%.md}; case $n in Home|_Sidebar) continue;; esac; grep -q "($n)" _Sidebar.md || echo "NOT IN SIDEBAR: $n"; done
# Every sidebar link has a page
grep -o '([A-Za-z0-9-]*)' _Sidebar.md | tr -d '()' | while read n; do [ -f "$n.md" ] || echo "DEAD SIDEBAR LINK: $n"; done
# Every internal link has a page
grep -oh '](\([A-Z][A-Za-z0-9-]*\))' *.md | sed 's/](\(.*\))/\1/' | sort -u | while read n; do [ -f "$n.md" ] || echo "DEAD LINK: $n"; done
# No plural pronouns outside code blocks
for f in *.md; do awk '/^```/{c=!c;next} !c' "$f" | grep -inwE "we|us|our|ours|ourselves|let's" | sed "s|^|$f:|"; done
# Every permalink resolves
grep -oh 'https://github.com/mikeciav/tower-defense-poc/blob/[^) ]*' *.md | sort -u | while read u; do c=$(curl -s -o /dev/null -w '%{http_code}' "${u%%#*}"); [ "$c" = 200 ] || echo "BAD $c $u"; done
# Every permalink's last line exists at that commit (set REPO to your clone of this repo)
REPO=~/code/tower-defense-poc
grep -oh 'https://github.com/mikeciav/tower-defense-poc/blob/[^) ]*#L[0-9L-]*' *.md | sort -u | while read u; do r=${u#*/blob/}; sha=${r%%/*}; file=${r#*/}; file=${file%%#*}; last=${u##*L}; n=$(git -C "$REPO" show "$sha:$file" | wc -l); [ "$last" -le "$n" ] || echo "PAST EOF ($n lines): $u"; done
```

Note: don't name a shell variable `path` in these loops. In zsh it's tied to `PATH`, and every command after it fails with "command not found".
