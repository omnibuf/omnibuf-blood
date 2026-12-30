# omnibuf-blood

[![CI](https://github.com/omnibuf/omnibuf-blood/actions/workflows/ci.yml/badge.svg)](https://github.com/omnibuf/omnibuf-blood/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/omnibuf/omnibuf-blood)](https://github.com/omnibuf/omnibuf-blood/releases/latest)
[![OmniBuf Spec: v1](https://img.shields.io/badge/OmniBuf%20Spec-v1-FF4F18)](https://omnibuf.com/spec/v1)
[![License: Apache-2.0](https://img.shields.io/badge/License-Apache--2.0-blue.svg)](./LICENSE)
[![Website](https://img.shields.io/badge/website-omnibuf.com-111111?style=flat&labelColor=111111&color=D4FF33)](https://omnibuf.com/blood)
[![BloodPkg](https://bloodpkg.org/badge/omnibuf/omnibuf-blood.svg)](https://bloodpkg.org/pkg/omnibuf/omnibuf-blood/)

Pure safe Blood (`caps: []`, zero dependencies, zero `std.Unsafe`) runtime for the [OmniBuf v1](https://omnibuf.com/spec/v1) binary wire format.

## Features

- **Zero dependencies and zero capabilities (`caps: []`):** Safe to add directly to sandboxed Blood projects via `blood pkg add`.
- **Single-pass `Encoder`:** 1/2/4/9-byte Prefix-Varint encoding, reusable zero-memset scratch buffers, and canonical in-place container backpatching.
- **Bounded `Decoder`:** Shared `DecodeBudget` (`max_message_bytes`, `max_depth`, `max_elements`, `max_alloc_bytes`), SIMD UTF-8 validation (`std.bytes.validate_utf8`), and zero-copy `Span` readers.
- **Zero-decode `Opaque` views:** O(1) header-hopping field lookups (`get_*`, `get_nested_string_slice`) and surgical single-pass mutation (`splice_raw`, `splice_u64`, `splice_submsg_field`, `delete_field`) without deserializing sibling fields.
- **Schema-less `Blind` inspection:** Dynamic `decode_blind` and canonical RFC 8785 / ES6 `decode_blind_json` with trailing `Field #0` (`SchemaMeta`) resolution.
- **520/520 conformance verified:** Passes every Tier 3 (`TIER_ANNOTATED_STRUCT`) and Tier 4 (`TIER_BLIND`) test in the shared OmniBuf conformance suite.

## Install

```bash
blood pkg add --name=omnibuf --tag=v0.1.0 https://github.com/omnibuf/omnibuf-blood.git
```

## Quickstart

```blood
namespace example

pub fn roundtrip() -> u64 fails { omnibuf.Error } {
    let enc = omnibuf.Encoder.new()
    enc.write_uint_field(1u32, 64_512u64)
    enc.write_string_field(2u32, "edge-rtr-fra01")
    let loc = enc.begin_submsg_field(9u32)?
    enc.write_string_field(3u32, "Frankfurt")
    enc.end_container(loc)
    enc.write_uint_field(11u32, 9_876_543_210u64)

    let wire = enc.view_of()

    // Zero-decode Opaque lookup and surgical mutation
    let op = omnibuf.Opaque.new()
    let city = op.get_nested_string_slice(wire, 9u32, 3u32)?
    assert std.bytes.eq(city, "Frankfurt")

    let patched = omnibuf.Encoder.new()
    op.splice_u64(wire, 11u32, 9_876_543_211u64, mut patched)?
    op.get_u64(patched.view_of(), 11u32)?
}
```

## Benchmarks

Measured sequentially on an Apple M1 Pro with Blood `0.0.26` (`--opt 3`), comparing `omnibuf` against Blood's official `pkg/proto` and `std.json` (`@derive(std.Json)`) on the canonical `PeerUpdate` workload:

| Operation | OmniBuf (Blood) | Protobuf (`pkg/proto`) | JSON (`std.json`) | Speedup vs Protobuf |
| --- | ---: | ---: | ---: | ---: |
| Full Message Encode | 93 ns | 109 ns | 617 ns | 1.17x |
| Full Message Decode | 77 ns | 338 ns | 1,102 ns | 4.39x |
| Nested Field Lookup (`location.city`) | 55 ns | 339 ns | 1,095 ns | 6.16x |
| Single-Field Mutation (`sequence`) | 48 ns | 458 ns | 1,745 ns | 9.54x |
| Large Embedded Encode (>16 KiB) | 885 ns | 1,172 ns | 5,084 ns | 1.32x |
| Embedded Growth Mutation (>16 KiB) | 493 ns | 2,818 ns | 8,384 ns | 5.72x |

## Development

```bash
just lint         # blood check + blood lint across library, conformance, and benchmarks
just test         # release-mode unit and security regression tests
just conformance  # run shared 520-case OmniBuf conformance suite
just bench        # run PeerUpdate benchmark suite and update testdata/benchmarks.json
just ci           # lint + test + conformance
```
