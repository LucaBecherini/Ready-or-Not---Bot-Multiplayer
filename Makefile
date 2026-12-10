# Makefile RoNBotMultiplayer: entry point for the project checks.
#
# The same checks run locally and in CI (.github/workflows/ci.yml calls `make ci-check`), so
# there is a single definition of "the build is green". `make` or `make help` lists the targets.
# Recipes are POSIX sh: on Windows run make from Git Bash (not cmd or PowerShell).

.DEFAULT_GOAL := help
MAKEFLAGS += --no-print-directory

PKG_DIR  := RoN-Bot-Multiplayer-package
MAIN_LUA := $(PKG_DIR)/RoN-Bot-Multiplayer/Scripts/main.lua
# UE4SS embeds Lua 5.4: check the syntax with the same dialect.
LUAC     ?= luac5.4

# No target produces a file with its own name.
.PHONY: lua-syntax package-check diagnostics-check ci-check whitespace check help

lua-syntax: ## Lua 5.4 syntax of main.lua (requires luac5.4, e.g. `apt install lua5.4`)
	@command -v $(LUAC) >/dev/null 2>&1 || { echo "error: $(LUAC) not found; install Lua 5.4 or set LUAC=<path>" >&2; exit 1; }
	$(LUAC) -p "$(MAIN_LUA)"
	@echo "lua syntax: ok"

package-check: ## Package files present and 0.0.0-dev version placeholders intact
	@sh scripts/check-package.sh "$(PKG_DIR)"

# DIAGNOSTICS polls game objects every second; two crashes (2026-12-09/10) happened while it
# ran. It is a short-lived investigation switch and MUST NOT be committed as true.
diagnostics-check: ## DIAGNOSTICS must be false in main.lua (fails otherwise)
	@if grep -q '^local DIAGNOSTICS = true' "$(MAIN_LUA)"; then \
		echo "error: DIAGNOSTICS = true in main.lua; set it to false before committing" >&2; exit 1; \
	fi
	@echo "diagnostics: off"

ci-check: lua-syntax package-check diagnostics-check ## CI gate (ci.yml): Lua syntax, package files and placeholders, DIAGNOSTICS off

whitespace: ## No whitespace errors in tracked changes (git diff --check)
	@git diff --check HEAD && echo "whitespace: ok"

check: ci-check whitespace ## Full local gate (Definition of Done): ci-check + whitespace

help: ## Show this help
	@printf "Available commands:\n"
	@grep -hE '^[a-zA-Z0-9_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  %-18s %s\n", $$1, $$2}'
