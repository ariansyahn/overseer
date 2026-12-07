<div align="center">

<h1><img src="docs/images/logo-640.png" alt="Overseer" width="320"></h1>

**Mission control for parallel agent work — on GitHub or AntCode, with Linear or Notion tickets.**

[![License: MIT](https://img.shields.io/github/license/ariansyahn/overseer)](LICENSE)
![macOS](https://img.shields.io/badge/platform-macOS-lightgrey)
[![Tern 0.9.15+](https://img.shields.io/badge/Tern-0.9.15%2B-blue)](https://docs.stencil.so/tern/)
[![Upstream](https://img.shields.io/badge/fork%20of-mmnavarr%2Foverseer-555)](https://github.com/mmnavarr/overseer)

One panel for every branch you have in flight: its worktree, its agents, its pull request and its ticket.<br>
Click a row and you're in that branch's own workspace.

<img src="docs/images/tour.png" alt="A tour of Overseer: the Projects panel with an agent asking a question, sub-worktrees folding and unfolding, a sub-worktree's agent at work, the right-click menu, and Visualize PR" width="900">

</div>

---

This is a fork of [mmnavarr/overseer](https://github.com/mmnavarr/overseer), a [Tern](https://docs.stencil.so/tern/) plugin that keeps your parallel agents, worktrees, PRs and tickets in one panel. The fork adds **AntCode** (Ant Group's GitLab-based code host, `globaltech-code.alipay.com`) and **Notion** tickets, and keeps everything upstream does for GitHub and Linear.

## What the fork adds

| | GitHub repo | AntCode repo |
|---|:-:|:-:|
| Session per worktree, agent status on every row, sub-worktrees, coordination | ✓ | ✓ |
| PR badge on the row (open · draft · merged · closed) | ✓ `gh` | ✓ AntCode API |
| **New worktree › Pull request** (pick an open PR, or paste its link) | ✓ | ✓ |
| **Visualize PR** with [PR Lens](https://prlens.dev) | ✓ | ✓ diff from local git |
| Ticket link from the branch name (`feature/NPT-123-…`) | Linear | Notion (default), or Linear |
| Start work from a ticket ("Create an overseer worktree for NPT-123") | ✓ | ✓ the agent reads the Notion ticket |

Overseer picks the code host from each project's `origin`, so GitHub projects behave exactly as upstream.

## Install

```sh
tern plugin install github.com/ariansyahn/overseer
```

Remove upstream first if you have it: `tern plugin remove overseer`. Press <kbd>⌘</kbd><kbd>⌥</kbd><kbd>⇧</kbd><kbd>P</kbd> to open Projects.

**You'll need** macOS, [Tern](https://docs.stencil.so/tern/) 0.9.15 or later, and [Worktrunk](https://worktrunk.dev) (`brew install worktrunk`; tested with 0.40, 0.81 and 0.83). Then add what your repos use:

| For | Set up |
|---|---|
| AntCode PRs | An AntCode personal access token in `~/.antcode_token` (mode 600). **Settings › Integrations › AntCode › Connect** asks for it in a terminal without echoing it. Read access is enough. |
| Notion tickets | Nothing. Links use Notion's Unique ID URLs, `notion.so/NPT-123`. |
| GitHub PRs | [GitHub CLI](https://cli.github.com) (`gh`), signed in |
| Linear tickets | [Linear CLI](https://github.com/schpet/linear-cli) (`linear`), signed in |
| Ticket agents, Visualize PR, agent-made sub-worktrees | [omp](https://omp.sh) (Overseer links its omp side itself) |

**Update** with the **Update** button beside the cog, or `tern plugin install github.com/ariansyahn/overseer --force`. **Uninstall** with `tern plugin remove overseer` and `omp plugin uninstall overseer-omp`.

## Use it

1. **Show Projects** with <kbd>⌘</kbd><kbd>⌥</kbd><kbd>⇧</kbd><kbd>P</kbd>.
2. **Add a repo** with **+** in the panel's header.
3. **Open a worktree** by clicking its row.
4. **Start a new one** with **+** next to a project: a new branch, an existing branch, or an open pull request (an AntCode `…/pull_requests/2106` link works too).
5. **Right-click** a worktree or project for everything else. The cog opens **Settings**: per project the base branch, **Ticket links** (Auto · Notion · Linear), the Linear workspace and agent coordination; your AntCode, GitHub and Linear sign-ins; keep-awake; the changelog.

<table>
<tr>
<td width="50%"><img src="docs/images/panel.png" alt="The Projects panel with sub-worktrees, agent states and PR badges"></td>
<td width="50%">

| You see | It means |
|---|---|
| ● green | Session open |
| ● pulsing green · amber · red | Agent working · creating the worktree · deleting it |
| ? in an amber circle | Agent waiting for you |
| ✓ green · ! red | Agent finished · failed while you were away |
| ○ hollow | No session yet |
| **✱** amber | Uncommitted changes |
| **▾ 3** | Three sub-worktrees (click to fold) |
| 🧊 | Parked in the Ice Box |
| PR icon · ticket icon | The branch's PR on GitHub or AntCode · its Notion or Linear ticket |

</td>
</tr>
</table>

### Tickets

The first uppercase id in a branch name is its ticket: `feature/NPT-60708-hide-dana-plus` → `NPT-60708`.

- **Auto** (the default): Notion for AntCode projects, Linear for the rest when a Linear workspace is known.
- **Notion** links to `https://www.notion.so/NPT-60708`. This works for every Notion database whose **ID** property has a prefix. Neptune's `NPT` does.
- Ask Tern's assistant *"Create an overseer worktree for NPT-60708"*: you get `feature/NPT-60708`, its session, and an omp agent that reads the ticket with its Notion tools and asks questions before it starts.

### Visualize a PR

Right-click a worktree with a pull request → **Visualize PR**. omp draws the PR with PR Lens on your Mac: an architecture view, a data flow when there's a sequence to follow, and a walkthrough. For AntCode, Overseer reads the PR's base and head commits from the API, fetches the two branches from `origin`, and takes the diff from local git. It's read-only: nothing is pushed, commented or published.

## How it works

```mermaid
flowchart LR
    you(["You"]) --> panel["Projects panel"]
    panel -- "create / remove" --> wt["Worktrunk"]
    wt --> trees[("git worktrees")]
    panel -- "one session each" --> sessions["Tern sessions"]
    sessions --> agents["omp · claude · codex · …"]
    panel -. "PR state (gh)" .-> gh["GitHub"]
    panel -. "PR state (REST, read-only)" .-> antcode["AntCode"]
    panel -. "ticket links" .-> tickets["Notion · Linear"]
```

The AntCode token travels only as a request header. It is never passed on a command line, stored in Overseer's settings, or written to its logs.

## Troubleshooting

- **No AntCode PR badges.** Check **Settings › Integrations › AntCode**. A missing or expired token shows there; **Connect** replaces it. Badges cover the newest 100 PRs of the repository.
- **A Notion ticket link opens a "page not found".** That prefix is not a Notion Unique ID prefix, or you can't see the database. Pick **Linear** for the project in Settings.
- **"Worktrunk (wt) was not found".** Run `brew install worktrunk`.
- **Anything else.** **Show Overseer's operation log** in the command palette shows what Overseer did and how it ended. [AGENTS.md](AGENTS.md) is the full reference.

## Contributing

Issues and pull requests are welcome on this fork. Changes that are not AntCode- or Notion-specific belong [upstream](https://github.com/mmnavarr/overseer). [CONTRIBUTING.md](CONTRIBUTING.md) has the checklist; [AGENTS.md](AGENTS.md) explains how Overseer works.

## Credits

[Overseer](https://github.com/mmnavarr/overseer) by Malcolm Navarro, MIT. Built on [Tern](https://docs.stencil.so/tern/), [Worktrunk](https://worktrunk.dev) and [omp](https://omp.sh). PR icons from [Primer Octicons](https://primer.style/octicons/); Visualize PR draws with [PR Lens](https://prlens.dev); the Linear and Notion marks are trademarks of their owners. See [CHANGELOG.md](CHANGELOG.md) for releases and [LICENSE](LICENSE) (MIT).
