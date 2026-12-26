# Delegate to the game so its commands also work from its own directory.
GAME ?= zawgyi-rl-platformer
.DEFAULT_GOAL := help

.PHONY: help setup run train build pack apk a
help setup run train build pack apk a:
	@$(MAKE) --no-print-directory -C "$(GAME)" $@
