.PHONY: build test examples icons

build:
	swift build --build-tests --explicit-target-dependency-import-check error

# The Markdown suites draw on the main thread one after another, and time out beside the others.
test: build
	swift test --skip-build --skip MarkdownKitTests
	swift test --skip-build --filter MarkdownKitTests --no-parallel

examples:
	swift run UIExamples

icons:
	cd scripts && pnpm install --frozen-lockfile && node generate-hugeicons.ts
