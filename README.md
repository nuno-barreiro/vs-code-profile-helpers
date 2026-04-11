# vs-code-profile-helpers

Stop toggling VS Code extensions manually. This repo keeps stack-based profiles at user level so the right extensions load automatically per repo — nothing committed into your projects.

Works with your repos directory (default `~/Repos`) and profiles for Elixir, Java, Rails, Python, Web, Scala, and DotNet.

## Requirements

- **macOS** — the setup script uses `osascript` to detect running VS Code instances; the runtime helpers are macOS-tested only
- **zsh** — both scripts use zsh-only features (`typeset -A` associative arrays, `${${(%):-%x}:A:h}` path resolution, variable brace expansion). They are not compatible with bash or other shells
- **VS Code** with the `code` CLI available in `$PATH`

## What You Get

- Cleaner VS Code startup per repo
- Stack-specific extensions only where needed
- Shared extensions installed across all profiles
- Manual overrides when auto-detection is not enough
- Everything in home directory, not in project Git history

## Files

| File | Purpose |
|------|---------|
| `setup-vscode-profiles.zsh` | Bootstrap all profiles and install extensions (run once) |
| `vscode-profiles.zsh` | Runtime helper commands — source this from `~/.zshrc` |
| `vscode-profiles.rc.template` | Configuration template — copy to `vscode-profiles.rc` and edit |
| `vscode-profile-map.template` | Override map template — copy to `vscode-profile-map` and edit |

`vscode-profiles.rc` and `vscode-profile-map` are git-ignored so your personal settings are never committed.

## 1) Bootstrap Profiles Once

Copy `setup-vscode-profiles.zsh` to your home directory and run it:

```zsh
cp setup-vscode-profiles.zsh ~/
chmod +x ~/setup-vscode-profiles.zsh
~/setup-vscode-profiles.zsh
```

Or set up a single profile:

```zsh
~/setup-vscode-profiles.zsh Scala
```

The script installs a set of shared extensions into every profile, then the stack-specific ones on top.

> **VS Code must be fully quit before running.** The script writes directly to VS Code's profile storage. If VS Code is open it will overwrite those changes on exit. The script will abort with an error if it detects a running instance.

Re-running the script on an already set-up profile is safe and idempotent — existing profiles are not recreated, and extensions are updated to their latest versions.

## 2) Configure

Copy the rc template inside the repo and adjust it to your setup:

```zsh
cp vscode-profiles.rc.template vscode-profiles.rc
```

Open `vscode-profiles.rc` and set your repos directory:

```zsh
VSCODE_REPOS_DIR="$HOME/Repos"
```

Change this if your repos live somewhere else (e.g. `$HOME/code`, `$HOME/work`).

## 3) Hook the Runtime Helpers Into Your Shell

Add this line to `~/.zshrc`, pointing to wherever you cloned this repo:

```zsh
source "$HOME/Repos/vs-code-profile-helpers/vscode-profiles.zsh"
```

Then reload your shell:

```zsh
source ~/.zshrc
```

This gives you three commands:

### `copen [path|repo-name]`

Opens a repo in VS Code with the auto-detected profile.

```zsh
copen my-service        # resolves to $VSCODE_REPOS_DIR/my-service
copen .                 # current directory
copen ~/code/foo-api    # absolute path
```

Profile is detected from these files:

| Indicator | Profile |
|-----------|---------|
| `mix.exs` | Elixir |
| `build.sbt` | Scala |
| `pom.xml`, `build.gradle`, `gradlew` | Java |
| `Gemfile` | Rails |
| `requirements.txt`, `pyproject.toml`, `setup.py`, `Pipfile`, `poetry.lock` | Python |
| `package.json` | Web |

If no match is found, opens with the default profile.

### `vscode-map [dir] <profile>`

Pins a directory to a specific profile in `~/vscode-profile-map`.

```zsh
vscode-map ~/code/my-monorepo Scala
vscode-map ~/code/infra Default
vscode-map Python                    # pins current directory
```

Useful for monorepos, mixed stacks, or repos where indicator files are in subdirectories.

### `vscode-profiles [repos-dir]`

Scans `$VSCODE_REPOS_DIR` and prints the effective profile for every project (auto-detected or overridden). Pass an optional path to scan a different directory:

```zsh
vscode-profiles              # scans $VSCODE_REPOS_DIR
vscode-profiles ~/work       # scans a different directory
```

## 4) Keep Overrides in One Plain-Text Map

Copy the template inside the repo:

```zsh
cp vscode-profile-map.template vscode-profile-map
```

The format is one entry per line:

```text
/absolute/path/to/repo=ProfileName
```

Examples:

```text
/Users/you/code/bff-public-api=Scala
/Users/you/code/pd-java-skeleton=Java
/Users/you/code/infra=Default
```

Use `vscode-map` from the terminal to add entries without editing the file directly.

## Known Limitations

### Extension dependency bleed into the default profile

When installing an extension with `code --profile "X" --install-extension`, VS Code downloads the extension files to `~/.vscode/extensions/` globally. For some extensions — particularly those that ship companion or dependency extensions (e.g. `ms-dotnettools.csdevkit` auto-installs `ms-dotnettools.csharp` and `ms-dotnettools.vscode-dotnet-runtime`) — VS Code may register those companions in the **default profile** rather than only in the target named profile.

The result: after running `setup-vscode-profiles.zsh`, a handful of extensions may appear in your default profile even though you never explicitly installed them there. This is a VS Code CLI behaviour, not a bug in this repo.

**How to clean up:**

```zsh
# List what leaked into the default profile
code --list-extensions

# Uninstall each one
code --uninstall-extension <ext-id>
```

Re-running `setup-vscode-profiles.zsh` will not re-add them to the default profile, so the cleanup only needs to happen once after the initial setup.

### No CLI flag to force-open with the default profile

VS Code's `--profile` flag only works with **named** profiles. There is no CLI equivalent for "open with the default profile." `copen` works around this by writing the workspace association directly to VS Code's `storage.json` before opening, but this only works when VS Code is **not already running** for that workspace. If a workspace was previously opened with a named profile and VS Code is running, VS Code may reuse the last-used profile for that workspace. Use the profile picker in the VS Code status bar to switch manually in that case.

## Daily Flow

```zsh
cd ~/code
copen some-repo
```

## Tips

- Keep shared extensions truly shared. If something is stack-specific, move it out of shared.
- Re-run `setup-vscode-profiles.zsh` any time you edit extension lists to sync all profiles. It updates extensions to the latest version and skips profiles that already exist.
- VS Code must be fully quit before running `setup-vscode-profiles.zsh`.
- Once your repo root conventions are stable, you rarely need to touch this again.
