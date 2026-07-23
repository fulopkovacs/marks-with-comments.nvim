.PHONY: test lint format format-check docgen clean

PLENARY ?= $(HOME)/.local/share/nvim/lazy/plenary.nvim
SQLITE ?= $(HOME)/.local/share/nvim/lazy/sqlite.lua
FZF_LUA ?= $(HOME)/.local/share/nvim/lazy/fzf-lua

test:
	PLENARY="$(PLENARY)" SQLITE="$(SQLITE)" FZF_LUA="$(FZF_LUA)" nvim --headless --clean -u NONE \
		-c "set rtp+=$(PLENARY)" \
		-c "set rtp+=$(SQLITE)" \
		-c "set rtp+=$(FZF_LUA)" \
		-c "set rtp+=." \
		-c "lua require('plenary.test_harness').test_directory('spec', { minimal_init = 'spec/minimal_init.lua' })"

lint:
	selene lua plugin spec scripts

format:
	stylua .

format-check:
	stylua --check .

.deps/docgen.nvim:
	mkdir -p .deps
	git clone --depth 1 --branch v1.1.0 https://github.com/jamestrew/docgen.nvim $@

docgen: .deps/docgen.nvim
	nvim -l scripts/gendoc.lua
	nvim --headless --clean -u NONE -c "helptags doc" -c "qa"

clean:
	rm -rf .deps
