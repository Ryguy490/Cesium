#!/usr/bin/env python3
"""Verify that the combined Flash App contains the full relocated Hub payload."""

from __future__ import annotations

import argparse
import json
from pathlib import Path

RELOCATION_TABLE_OFFSET = 0x2A
MONITOR_JUMP_OFFSET = 0x1044


def u24le(data: bytes, offset: int) -> int:
    return data[offset] | (data[offset + 1] << 8) | (data[offset + 2] << 16)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("installer", type=Path)
    parser.add_argument("payload", type=Path)
    parser.add_argument("relocations", type=Path)
    args = parser.parse_args()

    raw = args.installer.read_bytes()
    exe = raw.find(b"eZ8")
    if exe < 0:
        raise ValueError("No embedded eZ8 Flash App header found in installer.")

    app_name = raw[exe + 3 : exe + 11].split(b"\0", 1)[0].decode("ascii", "replace")
    code_offset = u24le(raw, exe + 0x12)
    data_offset = u24le(raw, exe + 0x15)
    entry_offset = u24le(raw, exe + 0x1B)
    table_size = code_offset - RELOCATION_TABLE_OFFSET
    if table_size <= 0 or table_size % 6:
        raise ValueError(f"Invalid combined relocation table size: {table_size}.")

    count = table_size // 6
    table_start = exe + RELOCATION_TABLE_OFFSET
    pairs = [
        (u24le(raw, table_start + i * 6), u24le(raw, table_start + i * 6 + 3))
        for i in range(count)
    ]
    code = raw[exe + code_offset : exe + data_offset]
    payload = args.payload.read_bytes()
    hub_offset = code.find(payload)
    if hub_offset < 0 or code.find(payload, hub_offset + 1) >= 0:
        raise ValueError("Hub payload is missing or appears more than once in the combined code.")
    if app_name.lower() != "hub":
        raise ValueError(f"Expected Flash App name 'Hub', found {app_name!r}.")
    if entry_offset != code_offset:
        raise ValueError(
            f"Flash App entry {entry_offset:#x} does not point to the combined dispatcher at {code_offset:#x}."
        )

    original = json.loads(args.relocations.read_text(encoding="utf-8"))
    pair_set = set(pairs)
    expected = {(hub_offset + item["hole"], hub_offset + item["target"]) for item in original}
    missing = expected - pair_set
    if missing:
        sample = sorted(missing)[:5]
        raise ValueError(
            f"Combined app is missing {len(missing)} of {len(expected)} Hub relocations; "
            f"first missing pairs: {sample}."
        )

    monitor_operand = hub_offset + MONITOR_JUMP_OFFSET + 1
    monitor_instruction = code[hub_offset + MONITOR_JUMP_OFFSET : hub_offset + MONITOR_JUMP_OFFSET + 4]
    monitor_pairs = [target for hole, target in pairs if hole == monitor_operand]
    if monitor_instruction != b"\xC3\xFF\xFF\xFF":
        raise ValueError(f"Hub monitor jump was not patched: {monitor_instruction.hex()}.")
    if len(monitor_pairs) != 1:
        raise ValueError(f"Expected one monitor trampoline relocation, found {len(monitor_pairs)}.")
    if not 0 <= monitor_pairs[0] < hub_offset:
        raise ValueError("Hub monitor trampoline is not located in the pre-Hub hybrid code.")

    entry_targets = [
        target for hole, target in pairs
        if target == hub_offset + 0x0EEF and hole < hub_offset
    ]
    if not entry_targets:
        raise ValueError("No dispatcher relocation points to Hub's original startup routine.")

    report = {
        "app_name": app_name,
        "relocation_count": count,
        "original_hub_relocations": len(expected),
        "hub_relocations_found": len(expected - missing),
        "hub_payload_code_offset": hub_offset,
        "hub_payload_size": len(payload),
        "monitor_trampoline_code_offset": monitor_pairs[0],
        "entry_offset": entry_offset,
        "code_size": len(code),
    }
    print(json.dumps(report, indent=2))


if __name__ == "__main__":
    main()
