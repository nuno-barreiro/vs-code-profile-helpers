#!/usr/bin/env zsh
# =============================================================================
# VS Code Profile Setup Script
# Creates stack-specific profiles and installs extensions into each.
#
# Requirements:
#   - zsh (uses typeset -A and other zsh-only constructs; not bash-compatible)
#   - macOS (uses osascript to detect running VS Code instances)
#   - VS Code with the `code` CLI available in $PATH
#
# Usage:
#   chmod +x ~/setup-vscode-profiles.zsh
#   ./setup-vscode-profiles.zsh              # Set up all profiles
#   ./setup-vscode-profiles.zsh Elixir       # Set up a single profile
# =============================================================================

set -e

# -----------------------------------------------------------------------------
# Guard: VS Code must not be running (it caches storage.json in memory and
# would overwrite our profile entries on exit)
# -----------------------------------------------------------------------------
vscode_count=$(osascript -e 'tell application "System Events" to count (every process whose bundle identifier is "com.microsoft.VSCode")' 2>/dev/null || echo 0)
if [[ "$vscode_count" -gt 0 ]]; then
  echo "✗ VS Code is currently running."
  echo "  Please quit VS Code completely before running this script,"
  echo "  otherwise newly created profiles will be lost when VS Code exits."
  exit 1
fi

# -----------------------------------------------------------------------------
# Shared extensions — installed into EVERY profile
# -----------------------------------------------------------------------------
shared_extensions=(
  # VS Code UI Customization
  vscode-icons-team.vscode-icons

  # AI & GitHub
  github.copilot-chat
  github.vscode-pull-request-github
  github.remotehub
  ms-vscode.remote-repositories
  ms-vscode.azure-repos

  # Formatting & config files
  esbenp.prettier-vscode
  tamasfe.even-better-toml
  redhat.vscode-yaml
  redhat.vscode-xml

  # Markdown
  bierner.markdown-mermaid
  davidanson.vscode-markdownlint

  # API & data
  humao.rest-client
  mechatroner.rainbow-csv

  # Infrastructure & containers
  hashicorp.terraform
  hashicorp.hcl
  ms-azuretools.vscode-docker
  ms-azuretools.vscode-containers
  ms-vscode-remote.remote-containers

  # Tools
  quicktype.quicktype
)

# -----------------------------------------------------------------------------
# Stack-specific extensions
# -----------------------------------------------------------------------------
elixir_extensions=(
  jakebecker.elixir-ls
  phoenixframework.phoenix
  samuel-pordeus.elixir-test
  zerokol.vscode-eex-beautify
)

java_extensions=(
  redhat.java
  vscjava.vscode-java-pack
  vscjava.vscode-java-debug
  vscjava.vscode-java-dependency
  vscjava.vscode-java-test
  vscjava.vscode-maven
  vscjava.vscode-gradle
  vscjava.vscode-spring-boot-dashboard
  vscjava.vscode-spring-initializr
  vmware.vscode-spring-boot
  vmware.vscode-boot-dev-pack
)

rails_extensions=(
  shopify.ruby-lsp
  bung87.rails
  bung87.vscode-gemfile
  sianglim.slim
)

python_extensions=(
  ms-python.python
  ms-python.vscode-pylance
  ms-python.debugpy
  ms-python.vscode-python-envs
  zeshuaro.vscode-python-poetry
  ms-toolsai.jupyter
  ms-toolsai.jupyter-keymap
  ms-toolsai.jupyter-renderers
  ms-toolsai.vscode-jupyter-cell-tags
  ms-toolsai.vscode-jupyter-slideshow
)

web_extensions=(
  dbaeumer.vscode-eslint
  yoavbls.pretty-ts-errors
  codeandstuff.package-json-upgrade
)

scala_extensions=(
  scalameta.metals
  scala-lang.scala
)

dotnet_extensions=(
  ms-dotnettools.dotnet-maui
  ms-dotnettools.csdevkit
)

# -----------------------------------------------------------------------------
# Profile map: name → extensions array
# -----------------------------------------------------------------------------
profiles=(Elixir Java Rails Python Web Scala DotNet)

typeset -A profile_extensions
profile_extensions[Elixir]="elixir_extensions"
profile_extensions[Java]="java_extensions"
profile_extensions[Rails]="rails_extensions"
profile_extensions[Python]="python_extensions"
profile_extensions[Web]="web_extensions"
profile_extensions[Scala]="scala_extensions"
profile_extensions[DotNet]="dotnet_extensions"

# -----------------------------------------------------------------------------
# Helper: create all needed profiles in storage.json upfront, before any
# `code --install-extension` calls run. This avoids a race condition where
# concurrent VS Code CLI processes overwrite storage.json and erase profiles
# we added mid-run.
# -----------------------------------------------------------------------------
create_profiles_upfront() {
  local profiles_to_create=("$@")
  local missing=()

  for profile in "${profiles_to_create[@]}"; do
    if ! code --profile "$profile" --list-extensions &>/dev/null; then
      missing+=("$profile")
    fi
  done

  [[ ${#missing[@]} -eq 0 ]] && return 0

  echo "Creating profiles: ${missing[*]}"
  _VSCODE_PROFILES="${missing[*]}" python3 - <<'PYEOF'
import json, os, uuid, sys
from pathlib import Path

profile_names = os.environ.get('_VSCODE_PROFILES', '').split()
storage_path = Path.home() / 'Library/Application Support/Code/User/globalStorage/storage.json'

with open(storage_path) as f:
    storage = json.load(f)

existing = {p.get('name') for p in storage.get('userDataProfiles', [])}
profiles = storage.get('userDataProfiles', [])

for name in profile_names:
    if name in existing:
        continue
    location = uuid.uuid4().hex[:8]
    profiles.append({'location': location, 'name': name})
    profile_dir = Path.home() / f'Library/Application Support/Code/User/profiles/{location}'
    profile_dir.mkdir(parents=True, exist_ok=True)

storage['userDataProfiles'] = profiles

with open(storage_path, 'w') as f:
    json.dump(storage, f, indent=2)
PYEOF
}

# -----------------------------------------------------------------------------
# Helper: install a list of extensions into a named profile
# -----------------------------------------------------------------------------
install_extensions() {
  local profile="$1"
  shift
  local extensions=("$@")

  for ext in "${extensions[@]}"; do
    echo "  → $ext"
    code --profile "$profile" --install-extension "$ext" --force 2>&1 | grep -v "^$" || true
  done
}

# -----------------------------------------------------------------------------
# Main setup logic
# -----------------------------------------------------------------------------
setup_profile() {
  local profile="$1"
  local stack_array_name="${profile_extensions[$profile]}"

  if [[ -z "$stack_array_name" ]]; then
    echo "Unknown profile: $profile"
    echo "Available profiles: ${profiles[*]}"
    exit 1
  fi

  # Dynamically reference the stack extensions array
  local -a stack_exts
  eval "stack_exts=(\"\${${stack_array_name}[@]}\")"

  echo ""
  echo "============================================"
  echo "  Setting up profile: $profile"
  echo "============================================"

  echo ""
  echo "[1/2] Installing shared extensions..."
  install_extensions "$profile" "${shared_extensions[@]}"

  echo ""
  echo "[2/2] Installing $profile-specific extensions..."
  install_extensions "$profile" "${stack_exts[@]}"

  echo ""
  echo "✓ Profile '$profile' ready."
}

# -----------------------------------------------------------------------------
# Entry point
# -----------------------------------------------------------------------------
if [[ -n "$1" ]]; then
  # Single profile mode
  create_profiles_upfront "$1"
  setup_profile "$1"
else
  # All profiles
  create_profiles_upfront "${profiles[@]}"
  echo "Setting up all VS Code profiles: ${profiles[*]}"
  for profile in "${profiles[@]}"; do
    setup_profile "$profile"
  done
  echo ""
  echo "All profiles set up successfully."
  echo ""
  echo "Next steps:"
  echo "  1. Open any workspace folder in VS Code"
  echo "  2. Click the profile name in the bottom-left status bar"
  echo "  3. Select 'Apply Profile to Workspace' to auto-switch profiles"
fi
