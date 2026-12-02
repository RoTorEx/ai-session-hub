.PHONY: bench install install-local build run test lint fmt check version package-release smoke-install release release-push

CARGO_TARGET_DIR ?= $(HOME)/construction_side/ai-session-hub/target
DIST_DIR ?= $(HOME)/construction_side/ai-session-hub/dist
INSTALL_DIR ?= $(HOME)/.toolbelt/ai-session-hub
export CARGO_TARGET_DIR

build:
	cargo build --release --locked

install: install-local

install-local: package-release
	sh scripts/install.sh --archive "$(DIST_DIR)/ai-session-hub-macos-aarch64.tar.gz" --install-dir "$(INSTALL_DIR)"

bench: build
	"$(CARGO_TARGET_DIR)/release/ai-session-hub" benchmark --samples 20

run:
	cargo run --locked --

test:
	cargo test --locked --all-targets

lint:
	cargo clippy --locked --all-targets -- -D warnings

fmt:
	cargo fmt --all

check:
	cargo fmt --all -- --check
	cargo clippy --locked --all-targets -- -D warnings
	cargo test --locked --all-targets
	cargo build --release --locked
	sh -n scripts/install.sh scripts/package-release.sh scripts/release.sh
	python3 scripts/check-delivery.py
	python3 scripts/benchmark-intervals.py --help >/dev/null

version:
	cargo run --locked -- --version

package-release: build
	sh scripts/package-release.sh "$(CARGO_TARGET_DIR)/release/ai-session-hub" "$(DIST_DIR)"

smoke-install: package-release
	python3 scripts/check-delivery.py --archive "$(DIST_DIR)/ai-session-hub-macos-aarch64.tar.gz"

release:
	sh scripts/release.sh

release-push:
	@set -eu; \
	test "$$(git branch --show-current)" = main || { echo "Release push requires main" >&2; exit 1; }; \
	test -z "$$(git status --porcelain)" || { echo "Release push requires a clean checkout" >&2; exit 1; }; \
	version="$$(sed -n 's/^version = "\(.*\)"/\1/p' Cargo.toml | head -n 1)"; \
	tag="refs/tags/v$$version"; \
	test "$$(git cat-file -t "$$tag")" = tag || { echo "Expected annotated $$tag" >&2; exit 1; }; \
	test "$$(git rev-parse "$$tag^{commit}")" = "$$(git rev-parse HEAD)" || { echo "$$tag must identify HEAD" >&2; exit 1; }; \
	git push --no-follow-tags origin refs/heads/main:refs/heads/main; \
	git push --no-follow-tags origin "$$tag:$$tag"
