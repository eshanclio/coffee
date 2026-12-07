# Coffee — macOS menu bar keep-awake app.
# Run `make` or `make help` to list targets.
#
# Variables:
#   SWIFTPM_FLAGS  extra flags for every SwiftPM call, e.g. SWIFTPM_FLAGS=--disable-sandbox
#                  (only needed inside sandboxed shells such as coding agents)
#   FILTER         run only matching tests, e.g. make test FILTER=AwakeDuration

SHELL := /usr/bin/env bash
.SHELLFLAGS := -euo pipefail -c
.DEFAULT_GOAL := help

APP           := build/Coffee.app
INSTALLED_APP := /Applications/Coffee.app
SWIFT_SOURCES := Sources Tests Package.swift
SWIFTPM_FLAGS ?=
FILTER        ?=

export SWIFTPM_FLAGS

.PHONY: help build release app install uninstall run test lint format icon verify clean

help: ## List available targets
	@awk 'BEGIN {FS = ":.*## "} /^[a-zA-Z_-]+:.*## / {printf "  \033[36m%-10s\033[0m %s\n", $$1, $$2}' $(MAKEFILE_LIST)

build: ## Debug build of all targets (fast compile check)
	swift build $(SWIFTPM_FLAGS)

release: ## Optimized release build of the executable
	swift build -c release $(SWIFTPM_FLAGS)

app: ## Assemble and ad-hoc sign build/Coffee.app
	scripts/build-app.sh

install: ## Build the app and install it to /Applications (restarts a running copy)
	scripts/build-app.sh install

uninstall: ## Quit Coffee and remove it from /Applications
	pkill -x Coffee || true
	rm -rf "$(INSTALLED_APP)"

run: app ## Build the app and launch it from build/
	pkill -x Coffee || true
	open "$(APP)"

test: ## Run the test suite (FILTER=<pattern> to narrow)
	scripts/test.sh $(SWIFTPM_FLAGS) $(if $(FILTER),--filter $(FILTER))

lint: ## Report style issues with swift-format; fails on any warning
	swift format lint --strict --recursive --parallel $(SWIFT_SOURCES)

format: ## Rewrite sources in place with swift-format
	swift format format --in-place --recursive --parallel $(SWIFT_SOURCES)

icon: ## Redraw Resources/AppIcon.icns from scripts/make-icon.swift
	swift scripts/make-icon.swift

verify: ## Show whether Coffee currently holds a power assertion
	@pmset -g assertions | grep "Coffee: Keep Awake" || echo "No Coffee assertion held (Keep Awake is off or the app is not running)."

clean: ## Remove SwiftPM and app build output
	swift package clean $(SWIFTPM_FLAGS) || true
	rm -rf .build build
