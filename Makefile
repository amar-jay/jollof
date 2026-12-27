# jollof dev loop. `make` lists targets. Everything runs in the hyprland-dev container;
# results land in out/shots/ and open in your image viewer (OPEN=0 to skip).
#
#   make build            once: image + Hyprland + Quickshell + Go tools
#   make view             the desktop as a live window on your screen
#   make up && make tour  headless session, then every panel + a contact sheet
#
# Vars: RES=2560x1440 (headless resolution)  P=<panel> (for shot)  OPEN=0  NAME=jollof-dev

DEV := scripts/dev.sh
export RES OPEN NAME IMAGE

.DEFAULT_GOAL := help
.PHONY: help image build tools view up down restart sync shot tour clip logs check sh ipc clean-caches ubuntu-test

help: ## list targets
	@awk 'BEGIN{FS=":.*## "} /^[a-z-]+:.*## /{printf "  \033[1mmake %-13s\033[0m %s\n", $$1, $$2}' $(MAKEFILE_LIST)
	@echo "  panels for P=: launcher controlcenter calendar overview settingsapp powermenu lock"

## ---- build
image: ## (re)build the container image (after Dockerfile changes)
	docker build --build-arg UID=$$(id -u) --build-arg GID=$$(id -g) -t $${IMAGE:-hyprland-dev} .

build: ## build Hyprland, Quickshell and the Go tools (clones sources on first run)
	scripts/build.sh

tools: ## rebuild just the Go tools (jollof CLI)
	scripts/build.sh tools

## ---- session
view: ## run the desktop as a window on your desktop (nested), live-reloading
	@$(DEV) up nested

up: ## start a headless session in the background
	@$(DEV) up headless

down: ## stop the session
	@$(DEV) down

restart: ## stop + start headless
	@$(DEV) down >/dev/null; $(DEV) up headless

sync: ## copy config/ edits (hypr, nvim, tmux, foot...) into the session and reload
	@$(DEV) sync

## ---- look at it
shot: ## screenshot (P=controlcenter opens a panel first)
	@$(DEV) shot $(P)

tour: ## screenshot every panel + contact sheet (out/shots/tour/)
	@$(DEV) tour

clip: ## record a ~12 s animation demo (out/shots/clip.mp4)
	@$(DEV) clip

## ---- debug
logs: ## recent Quickshell log
	@$(DEV) logs

check: ## Hyprland config errors, Quickshell warnings, go vet + tests
	@$(DEV) check

sh: ## shell inside the session (hyprctl, qs, grim ready to use)
	@$(DEV) sh

ipc: ## call shell IPC, e.g. make ipc C="wallpaper random"
	@$(DEV) ipc $(C)

clean-caches: ## drop the session's Neovim/tmux plugin downloads
	@$(DEV) clean-caches

ubuntu-test: ## install on a clean Ubuntu 26.04 container, start it, check it
	@scripts/test-ubuntu.sh
