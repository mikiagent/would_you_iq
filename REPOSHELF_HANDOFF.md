# RepoShelf Handoff: `would_you_iq`

> **IMPORTANT FOR AI AGENTS & DEVELOPERS:**
> This branch is a **dehydrated worktree snapshot** offloaded by [RepoShelf](https://github.com/mikiagent/reposhelf).
> **Do NOT merge this branch directly into `main` or `dev`**—it contains uncommitted/untracked work-in-progress and this temporary handoff file.
> Machine-readable metadata is available at [`.reposhelf/handoff.json`](.reposhelf/handoff.json).

## Snapshot Metadata

| Field | Value |
| :--- | :--- |
| Project | `would_you_iq` |
| Original Branch | `main` |
| Base Commit | `21adad2377cfb78e351a9203c23eb91d78371815` |
| Worktree | No (standard clone) |
| Dehydrated Ref | `refs/heads/dehydrated/main/would_you_iq-2026-12-16T05-42-46-203Z` |
| Shelved At | 2026-12-16T05:42:46.257Z |
| Source Host | `Milans-MacBook-Pro.local` |

## What Was In Progress

### Recent Commits on Base Branch

- `21adad2` (2026-12-10) Update legal and support pages for on-device SwiftUI 1.0
- `329799f` (2026-09-07) Confirm App Store Connect build validation
- `f67026d` (2026-09-07) Record TestFlight upload and account deletion deployment
- `c403c77` (2026-09-06) Record verified iOS build 7
- `7dec2bd` (2026-09-06) Prepare App Store compliance and release evidence

### Uncommitted Working Tree Changes

- **Untracked (13):**
  - `release-evidence/01-tasks.jpg`
  - `release-evidence/02-would-you.jpg`
  - `release-evidence/03-for-you.jpg`
  - `release-evidence/04-budget.jpg`
  - `release-evidence/05-settings.jpg`
  - `release-evidence/cold-launch.jpg`
  - `release-evidence/cold-launch.png`
  - `wouldyouiq/assets/images/icon-wouldyouiq-v2.png`
  - `wouldyouiq/assets/images/icon-wouldyouiq-v3-original.png`
  - `wouldyouiq/assets/images/icon-wouldyouiq-v3.png`
  - `wouldyouiq/assets/images/icon-wouldyouiq-v4-original.png`
  - `wouldyouiq/assets/images/icon-wouldyouiq-v4.png`
  - `wouldyouiq/assets/images/icon-wouldyouiq-v5-original.png`

## Missing Local Files & Environment Setup

### Vaulted Secrets (NOT Uploaded to GitHub)

The following secret/config files were **excluded from this snapshot** and encrypted locally in RepoShelf's AES-256-GCM vault on `Milans-MacBook-Pro.local`:

- `wouldyouiq/.env`

If you are an AI agent resuming on a **fresh machine**, you must recreate these files (for example from `.env.example`) before running the app or tests.

### Stripped Build & Dependency Folders

Rebuildable directories present before shelving: `wouldyouiq/ios/Pods`, `wouldyouiq/dist`, `wouldyouiq/ios/build`.

## How to Resume This Work

### Option A — On the Original Machine (Recommended)

```bash
reposhelf wake "would_you_iq"
```

This restores the exact uncommitted working tree, decrypts any vaulted `.env` files, removes these temporary handoff files, and cleans up the remote `dehydrated/` branch.

### Option B — Any AI Agent or Fresh Machine (Raw Git)

```bash
git fetch origin refs/heads/dehydrated/main/would_you_iq-2026-12-16T05-42-46-203Z:refs/reposhelf/restore
git checkout -B main 21adad2377cfb78e351a9203c23eb91d78371815
git read-tree --reset -u refs/reposhelf/restore
git reset --mixed 21adad2377cfb78e351a9203c23eb91d78371815
rm -f REPOSHELF_HANDOFF.md .reposhelf/handoff.json && rmdir .reposhelf 2>/dev/null || true
git update-ref -d refs/reposhelf/restore
```
