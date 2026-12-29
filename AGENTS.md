# omnibuf-blood

Pure safe Blood (`caps: []`, zero dependencies, zero `std.Unsafe`) implementation of the OmniBuf v1 binary wire format.

## Layout

- `package.blood` + `src/`: Root zero-dependency library package (`omnibuf`).
- `conformance/`: Standalone IPC harness (`conformance-blood`) implementing Tier 3 (`TIER_ANNOTATED_STRUCT`) and Tier 4 (`TIER_BLIND`) for the shared `conformance-runner`.
- `benchmarks/`: Standalone benchmark package comparing OmniBuf against Blood's official `pkg/proto` and `std.json`.

## Commands

- `just lint`: Typecheck, ownership check, and lint all three packages.
- `just test`: Run release-mode unit and security regression tests.
- `just conformance`: Build `bin/conformance-blood` and run the shared conformance suite.
- `just bench`: Run the `PeerUpdate` benchmark suite and write `testdata/benchmarks.json`.
- `just ci`: Run `lint`, `test`, and `conformance`.

## Safety Invariants

- Never use `std.Unsafe` or external C/FFI code in `src/` so consumers can depend on `omnibuf` via `blood pkg add github:omnibuf/omnibuf-blood@vX.Y.Z` with `caps: []`.
- Enforce `DecodeBudget` (`max_message_bytes`, `max_depth`, `max_elements`, `max_alloc_bytes`) across all decoders, Opaque readers, and Blind decoders.
- Validate UTF-8 on every `WIRE_STRING` (known, unknown, mismatched, Opaque, and Blind) and validate every segment of repeated `WIRE_SUBMSG` fields (Spec section 2).
