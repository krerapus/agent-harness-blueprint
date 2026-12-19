---
name: update-docs-release
description: >-
  Refresh blueprint-docs after a Blueprint release and open a pull request.
  Use when a contributor says a CLI, assets pack, or Homebrew release just
  shipped, asks to update the docs portal for that release, or names a
  release/<kind>-<version> branch for blueprint-docs. A person merges.
---

# Update docs for a release

Bring the portal in line with one release that already exists. Open a pull request. Do not merge it, and do not push `blueprint-docs` `master`.

This skill is for package contributors. It is not a consumer install command.

## Which release

The user names one of:

| Kind | Branch | Version comes from |
|---|---|---|
| `cli` | `release/cli-<version>` | The published CLI GitHub Release, not a newer local `VERSION` file |
| `core` (or another pack name) | `release/<pack>-<version>` | That pack's published release. Catalog version is a label, not proof of the GitHub Release |
| `formula` | `release/formula-<version>` | `Formula/blueprint.rb` `version` when it matches the URL release tag |

If they do not name kind and version, ask once and stop. Do not pick a release because a local file is ahead of the last tag.

Read the other two products only to label them. The pull request says which release triggered the run. It does not call the CLI, the pack, and the Formula one tested set.

## Branch

Work in `blueprint-docs` (sibling checkout, or the path the user gives).

1. `git fetch origin`
2. Create `release/<kind>-<version>` from `origin/master`
3. If that branch exists, stop and say so

## Pages

Check every Markdown page under `docs/`. Also check `versions.yaml` and the releases page.

Edit a page only when a fact no longer matches the repos or the triggering release: commands, install steps, repo roles, architecture, or version labels. Leave matching wording alone.

When you edit, cite the source. Label each version with the file or tag it came from. Do not invent a command, a flag, or a compatibility result.

Do not add a version switcher or `/v1/` routes.

A sub-agent may compare pages. You still run the build, the commit, and the pull request.

## Build and pull request

1. `npm run docs:build` in `blueprint-docs`. If it fails, fix the docs or stop. Do not open a pull request on a red build.
2. Commit on the release branch. Conventional message, no ticket id.
3. Push that branch only: `git push -u origin HEAD:release/<kind>-<version>`
4. `gh pr create` into `master`. Body lists pages checked, pages changed, the triggering release, the other versions with their sources, and what was not run (no install matrix).

Stop after the pull request URL. A person merges.
