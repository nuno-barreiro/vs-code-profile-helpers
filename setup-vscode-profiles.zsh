#!/usr/bin/env zsh
# =============================================================================
# VS Code Profile Setup Script
# Creates stack-specific profiles and installs extensions into each.
#
# Usage:
#   chmod +x ~/setup-vscode-profiles.zsh
#   ./setup-vscode-profiles.zsh              # Set up all profiles
#   ./setup-vscode-profiles.zsh Elixir       # Set up a single profile
# =============================================================================

set -e

# -----------------------------------------------------------------------------
# Shared extensions — installed into EVERY profile
# -----------------------------------------------------------------------------
shared_extensions=(
  # AI & GitHub
  anthropic.claude-code
  github.copilot-chat
  github.vscode-pull-request-github
  github.remotehub
  ms-vscode.remote-repositories
  ms-vscode.azure-repos

  # Editor UX
  vscodevim.vim
  pkief.material-icon-theme
  wayou.vscode-todo-highlight
  elijah-potter.harper              # Grammar/spell checker
  hediet.vscode-drawio

  # Formatting & config files
  esbenp.prettier-vscode
  tamasfe.even-better-toml
  redhat.vscode-yaml

  # Markdown
  bierner.markdown-mermaid
  davidanson.vscode-markdownlint
  willasm.obsidian-md-vsc

  # API & data
  humao.rest-client
  42crunch.vscode-openapi
  mechatroner.rainbow-csv
  mtxr.sqltools
  mtxr.sqltools-driver-mysql

  # Infrastructure & containers
  hashicorp.terraform
  hashicorp.hcl
  ms-azuretools.vscode-docker
  ms-azuretools.vscode-containers
  ms-vscode-remote.remote-containers
  amazonwebservices.aws-toolkit-vscode
  circleci.circleci

  # Build tools
  ms-vscode.makefile-tools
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
  redhat.vscode-xml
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
  cschlosser.doxdocgen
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
  ms-dotnettools.maui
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
  setup_profile "$1"
else
  # All profiles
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
