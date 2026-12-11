# ================================================
# Environment variables & PATH (loaded by all zsh invocations)
# ================================================

# Keep PATH entries unique across login, interactive, and nested shells
typeset -U path PATH

export EDITOR="nvim"
export VISUAL="nvim"
export MOZ_ENABLE_WAYLAND=1
export PNPM_HOME="$HOME/.local/share/pnpm"

# Rust / Cargo environment (if installed)
[[ -f "$HOME/.cargo/env" ]] && . "$HOME/.cargo/env"

# Prepend user & toolchain binary directories in priority order
path=(
  "$HOME/.local/bin"
  "$HOME/go/bin"
  /usr/local/go/bin(N)
  "$PNPM_HOME"
  "$HOME/.cargo/bin"
  "$HOME/.npm-global/bin"
  "$HOME/.rd/bin"(N)
  "$HOME/.local/share/gem/ruby"/*/bin(N[-1])
  $path
)
export PATH
