#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/common.sh"

dry_run=0
case "${1:-}" in
  --dry-run) dry_run=1 ;;
  '') ;;
  *) printf 'Usage: %s [--dry-run]\n' "$0" >&2; exit 2 ;;
esac

backup_stamp="$(date +%Y%m%d-%H%M%S)-$$"

require_source() {
  [[ -e "$1" ]] || { printf 'Missing source: %s\n' "$1" >&2; return 1; }
}
dotfiles_links require_source
require_source "$CODEX_PROFILE_TEMPLATE"

install_codex_profile() {
  local source="$CODEX_PROFILE_TEMPLATE" staged_profile
  if [[ -f "$CODEX_PROFILE_PATH" && ! -L "$CODEX_PROFILE_PATH" ]]; then
    printf 'KEEP    %s\n' "$CODEX_PROFILE_PATH"
    return
  fi
  if [[ -L "$CODEX_PROFILE_PATH" && -f "$CODEX_PROFILE_PATH" ]]; then
    source="$CODEX_PROFILE_PATH"
    printf 'COPY    %s (replace profile symlink)\n' "$CODEX_PROFILE_PATH"
  elif [[ -e "$CODEX_PROFILE_PATH" || -L "$CODEX_PROFILE_PATH" ]]; then
    printf 'Cannot read Codex profile: %s\n' "$CODEX_PROFILE_PATH" >&2
    return 1
  else
    printf 'COPY    %s -> %s\n' "$source" "$CODEX_PROFILE_PATH"
  fi
  if [[ "$dry_run" == 1 ]]; then
    return
  fi
  mkdir -p "$(dirname "$CODEX_PROFILE_PATH")"
  staged_profile="$(mktemp "${CODEX_PROFILE_PATH}.XXXXXX")"
  if ! cat "$source" > "$staged_profile" || ! mv -f "$staged_profile" "$CODEX_PROFILE_PATH"; then
    rm -f "$staged_profile"
    return 1
  fi
}
install_codex_profile

backup_and_link() {
  local source="$1" target="$2" backup
  if [[ -L "$target" && "$(readlink "$target")" == "$source" ]]; then
    printf 'OK      %s\n' "$target"
    return
  fi
  if [[ -e "$target" || -L "$target" ]]; then
    backup="${target}.backup.${backup_stamp}"
    printf 'BACKUP  %s -> %s\n' "$target" "$backup"
    if [[ "$dry_run" == 0 ]]; then
      [[ ! -e "$backup" && ! -L "$backup" ]]
      mv "$target" "$backup"
    fi
  fi
  printf 'LINK    %s -> %s\n' "$target" "$source"
  if [[ "$dry_run" == 0 ]]; then
    mkdir -p "$(dirname "$target")"
    ln -s "$source" "$target"
  fi
}
dotfiles_links backup_and_link
