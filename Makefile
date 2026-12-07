.PHONY: sync format lint typecheck check build

# ----------------------------------
# Dependencies
# ----------------------------------

sync:
	uv sync --frozen
	pnpm install --frozen-lockfile

# ----------------------------------
# Format / Lint / Typecheck
# ----------------------------------

format:
	-uv run ruff check --select I --fix . --quiet
	-uv run ruff format . --quiet
	-pnpm exec biome format --write .

lint:
	uv run ruff check .
	pnpm lint

typecheck:
	uv run basedpyright

check:
	uv run ruff check .
	uv run ruff format --check .
	uv run basedpyright
	pnpm check

# ----------------------------------
# Build
# ----------------------------------

build:
	@if [ -z "$$VERSION" ]; then \
		echo "VERSION not set, e.g. VERSION=0.2.0dev make build"; \
		exit 1; \
	fi
	VERSION="$$VERSION" uv run python build_pypi.py
