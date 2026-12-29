set shell := ["bash", "-euo", "pipefail", "-c"]

# Default recipe: run full local CI suite
default: ci

# Format all Blood source files (checks with blood lint --fix)
fmt:
    blood lint --fix
    cd conformance && blood lint --fix
    cd benchmarks && blood lint --fix

# Check formatting, typechecking, ownership, and lints across all packages
lint:
    blood check
    blood lint
    cd conformance && blood check && blood lint
    cd benchmarks && blood check && blood lint

# Run unit and security regression tests
test:
    blood test --release

# Build the native conformance IPC binary
build-conformance:
    mkdir -p bin
    cd conformance && blood build omnibuf_conformance.main --opt 3 -o ../bin/conformance-blood

# Run the shared OmniBuf conformance suite against bin/conformance-blood
conformance: build-conformance
    #!/usr/bin/env bash
    set -euo pipefail
    if command -v conformance-runner >/dev/null 2>&1; then
        RUNNER="conformance-runner"
    elif [ -x "../omnibuf-go/bin/conformance-runner" ]; then
        RUNNER="../omnibuf-go/bin/conformance-runner"
    else
        echo "conformance-runner not found; install with: go install github.com/omnibuf/omnibuf-go/cmd/conformance-runner@latest" >&2
        exit 1
    fi
    "$RUNNER" ./bin/conformance-blood

# Build and run the PeerUpdate benchmark suite (writes testdata/benchmarks.json)
bench:
    mkdir -p bin testdata
    cd benchmarks && blood build omnibuf_benchmarks.main --opt 3 -o ../bin/omnibuf-blood-bench
    ./bin/omnibuf-blood-bench testdata/benchmarks.json

# Run built-in statistical blood bench microbenchmarks
bench-micro:
    cd benchmarks && blood bench --samples 15 --warmup-ms 200 --min-ms 300

# Full CI gate
ci: lint test conformance
