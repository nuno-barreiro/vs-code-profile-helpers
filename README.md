# vs-code-profile-helpers

Stop toggling VS Code extensions manually. This repo keeps stack-based profiles at user level so the right extensions load automatically per repo — nothing committed into your projects.

Works with your repos directory (default `~/Repos`) and profiles for Elixir, Java, Rails, Python, Web, Scala, and DotNet.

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
