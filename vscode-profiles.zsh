# =============================================================================
# VS Code Profile Helpers
# Add to ~/.zshrc:
#   source "$HOME/Repos/vs-code-profile-helpers/vscode-profiles.zsh"
#
# Commands:
#   copen [path|repo-name]      Open a project with the auto-detected profile.
#                               Bare repo name (e.g. 'copen my-service') resolves
#                               to $VSCODE_REPOS_DIR/<name> automatically.
#   vscode-map [dir] <prof>     Manually pin a directory to a profile.
#   vscode-profiles [repos-dir] List detected/mapped profiles. Defaults to
#                               $VSCODE_REPOS_DIR; pass a path to scan elsewhere.
# =============================================================================

# Load user config (vscode-profiles.rc lives next to this script)
_VSCODE_SCRIPT_DIR="${${(%):-%x}:A:h}"
[[ -f "$_VSCODE_SCRIPT_DIR/vscode-profiles.rc" ]] && source "$_VSCODE_SCRIPT_DIR/vscode-profiles.rc"

# Fallback if rc file is missing
VSCODE_REPOS_DIR="${VSCODE_REPOS_DIR:-$HOME/Repos}"

# Path to the manual override map (format: /absolute/path=ProfileName)
_VSCODE_PROFILE_MAP="$_VSCODE_SCRIPT_DIR/vscode-profile-map"

# -----------------------------------------------------------------------------
# _vscode_detect_profile <dir>
# Prints the profile name for a directory, or "" if none matches.
# Checks the manual override map first, then falls back to indicator files.
# -----------------------------------------------------------------------------
_vscode_detect_profile() {
  local dir
  dir=$(realpath "${1:-.}" 2>/dev/null || echo "${1:-.}")

  # 1. Check manual override map
  if [[ -f "$_VSCODE_PROFILE_MAP" ]]; then
    local mapped
    mapped=$(grep -m1 "^${dir}=" "$_VSCODE_PROFILE_MAP" 2>/dev/null | cut -d= -f2-)
    if [[ -n "$mapped" ]]; then
      echo "$mapped"
      return
    fi
  fi

  # 2. Auto-detect from indicator files
  if   [[ -f "$dir/mix.exs" ]];                                                    then echo "Elixir"
    elif [[ -f "$dir/build.sbt" ]];                                                   then echo "Scala"
    elif [[ -f "$dir/pom.xml" ]] || [[ -f "$dir/build.gradle" ]] ||
       [[ -f "$dir/build.gradle.kts" ]] || [[ -f "$dir/gradlew" ]];               then echo "Java"
  elif [[ -f "$dir/Gemfile" ]];                                                     then echo "Rails"
  elif [[ -f "$dir/requirements.txt" ]] || [[ -f "$dir/pyproject.toml" ]] ||
       [[ -f "$dir/setup.py" ]] || [[ -f "$dir/Pipfile" ]] ||
       [[ -f "$dir/poetry.lock" ]];                                                 then echo "Python"
  elif [[ -f "$dir/package.json" ]];                                                then echo "Web"
  else echo ""
  fi
}

# -----------------------------------------------------------------------------
# copen [path-or-repo-name]
# Opens a project in VS Code with the correct profile.
# With no argument, opens the current directory.
# -----------------------------------------------------------------------------
copen() {
  local input="${1:-.}"
  local dir

  # Resolve bare repo name (no slashes, doesn't start with . or /) → $VSCODE_REPOS_DIR/<name>
  if [[ "$input" != "." ]] && [[ "$input" != /* ]] && [[ "$input" != ~* ]] &&
     [[ "$input" != ./* ]] && [[ -d "$VSCODE_REPOS_DIR/$input" ]]; then
    dir="$VSCODE_REPOS_DIR/$input"
  else
    dir="$input"
  fi

  if [[ ! -d "$dir" ]]; then
    echo "copen: directory not found: $dir"
    return 1
  fi

  local profile
  profile=$(_vscode_detect_profile "$dir")

  if [[ -n "$profile" ]]; then
    echo "→ $dir  [profile: $profile]"
    code --profile "$profile" "$dir"
  else
    echo "→ $dir  [default profile]"
    code "$dir"
  fi
}

# -----------------------------------------------------------------------------
# vscode-map [dir] <profile>
# Pins a directory to a specific profile in the override map.
# With only one argument, uses the current directory.
#   vscode-map Elixir              # pin cwd to Elixir
#   vscode-map ~/Repos/foo Python  # pin a specific path
# -----------------------------------------------------------------------------
vscode-map() {
  local dir profile

  if [[ $# -eq 1 ]]; then
    dir=$(realpath "." 2>/dev/null || echo ".")
    profile="$1"
  elif [[ $# -eq 2 ]]; then
    dir=$(realpath "$1" 2>/dev/null || echo "$1")
    profile="$2"
  else
    echo "Usage: vscode-map [directory] <profile>"
    echo "       Profiles: Elixir Java Rails Python Web (or 'Default' to clear override)"
    return 1
  fi

  # Remove existing entry for this path
  if [[ -f "$_VSCODE_PROFILE_MAP" ]]; then
    local tmp
    tmp=$(grep -v "^${dir}=" "$_VSCODE_PROFILE_MAP")
    echo "$tmp" > "$_VSCODE_PROFILE_MAP"
  fi

  if [[ "$profile" == "Default" ]]; then
    echo "→ Removed mapping for '${dir}' (will use auto-detection)"
  else
    echo "${dir}=${profile}" >> "$_VSCODE_PROFILE_MAP"
    echo "→ Mapped '${dir}' → $profile"
  fi
}

# -----------------------------------------------------------------------------
# vscode-profiles [repos-dir]
# Scans repos-dir (default: $VSCODE_REPOS_DIR) and prints the effective
# profile for every project.
# -----------------------------------------------------------------------------
vscode-profiles() {
  local repos_dir="${1:-$VSCODE_REPOS_DIR}"
  local col_w=45

  printf "%-${col_w}s %s\n" "Project" "Profile"
  printf "%-${col_w}s %s\n" "$(printf '%0.s-' {1..${col_w}})" "-------"

  for dir in "$repos_dir"/*/; do
    [[ -d "$dir" ]] || continue
    local name="${${dir%/}##*/}"
    local profile=$(_vscode_detect_profile "$dir")
    printf "%-${col_w}s %s\n" "$name" "${profile:-Default}"
  done
}
