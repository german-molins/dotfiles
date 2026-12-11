#!/usr/bin/env sh
set -eu

out="$(mktemp)"
trap 'rm -f "$out"' EXIT

nvim --headless \
    -c 'Lazy! load mason.nvim nvim-treesitter' \
    -c 'checkhealth vim.* lazy nvim-treesitter mason' \
    -c 'lua vim.wait(25000, function() return not vim.bo.modifiable end)' \
    -c "w! $out" \
    -c 'qa!' >/dev/null 2>&1

[ -s "$out" ] && ! grep '❌ ERROR' "$out" | grep -qv 'Graphics protocol'
