.PHONY: test lint format format-check

PLENARY ?= $(HOME)/.local/share/nvim/lazy/plenary.nvim
SQLITE ?= $(HOME)/.local/share/nvim/lazy/sqlite.lua

test:
	PLENARY="$(PLENARY)" SQLITE="$(SQLITE)" nvim --headless --clean -u NONE \
		-c "set rtp+=$(PLENARY)" \
		-c "set rtp+=$(SQLITE)" \
		-c "set rtp+=." \
		-c "lua require('plenary.test_harness').test_directory('spec', { minimal_init = 'spec/minimal_init.lua' })"

lint:
	selene .

format:
	stylua .

format-check:
	stylua --check .
