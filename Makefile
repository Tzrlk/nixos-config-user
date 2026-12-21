#!/usr/bin/env make

ROOT_DIR := $(dir $(realpath $(lastword $(MAKEFILE_LIST))))

# Function to resolve commands available via nix flakes.
.nix-cmd = $(shell command -v ${1} || echo "${CMD_NIX} run ${2} --")

CMD_NIX ?= nix
CMD_HOME_MANAGER ?= $(call .nix-cmd,home-manager,github:nix-community/home-manager)
CMD_NH ?= $(call .nix-cmd,nh,github:nix-community/nh)

SYSTEM ?= x86_64-linux

## NIX ########################################################################

define .nix
${CMD_NIX} ${1} \
	--extra-experimental-features 'flakes nix-command' \
	--accept-flake-config
endef

nix-%:
	$(call .nix,${*})

repl: .ALWAYS
	$(call .nix,${*})

develop: .ALWAYS
	$(call .nix,${*})

## FLAKE ######################################################################

define .nix-flake
$(call .nix,flake ${1})
endef

flake-%: .ALWAYS
	$(call .nix-flake,${*})

show: .ALWAYS
	$(call .nix-flake,${@})

## HOME #######################################################################

define .home
${CMD_HOME_MANAGER} ${1} \
	--option accept-flake-config true \
	--flake .\#${SYSTEM}
endef

home-%: .ALWAYS
	$(call .home,${*})

build: .ALWAYS
	$(call .home,${@})

switch: .ALWAYS
	$(call .home,${@})

## MISC #######################################################################
CMD_EDITORCONFIG_CHECKER ?= $(call .nix-cmd,editorconfig-checker,nixpkgs\#editorconfig-checker)
CMD_MDLINT               ?= $(call .nix-cmd,markdownlint,nixpkgs\#markdownlint-cli)
CMD_STATIX               ?= $(call .nix-cmd,statix,nixpkgs\#statix)
CMD_TYPENIX              ?= $(call .nix-cmd,typenix,github:ryanrasti/typenix)

lint: \
		editorconfig-checker \
		markdownlint \
		statix \
		typenix

editorconfig-checker: \
		.editorconfig-checker.json \
		.editorconfig \
		.ALWAYS
	@${CMD_EDITORCONFIG_CHECKER} \
		--config=${<}

markdownlint: \
		.markdownlint.yml \
		.ALWAYS
	@${CMD_MDLINT} \
		--config=${<} \
		--ignore 'result/**' \
		'**/*.md'

statix: \
		statix.toml \
		.ALWAYS
	@${CMD_STATIX} check

typenix: \
		tsconfig.json \
		.ALWAYS
	@${CMD_TYPENIX} --noEmit

## SETUP ######################################################################

setup: \
		/home/${USER}/.vimrc \
		| /home/${USER}/.config/home-manager/ \
		/home/${USER}/.local/state/nix/profiles/
.PHONY: setup

/home/${USER}/.config/home-manager/: \
		| /home/${USER}/.config/
	@ln -s "${ROOT_DIR}" "/home/${USER}/.config/home-manager"

/home/${USER}/.config/:
	@mkdir -p ${@}

/home/${USER}/.local/state/nix/profiles/:
	@mkdir -p ${@}

# Make config more editable.
/home/${USER}/.vimrc:
	@ln -sf '${ROOT_DIR}/home/vim/.vimrc' '${@}'

###############################################################################

## META #######################################################################
.ONESHELL:
.ALWAYS:
MAKEFLAGS += --no-builtin-rules
MAKEFLAGS += --no-builtin-variables
###############################################################################
