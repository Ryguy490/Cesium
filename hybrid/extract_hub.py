#!/usr/bin/env python3
"""Extract and validate the original TI Hub executable payload.

This does not build a hybrid app. It isolates the Hub code segment and its
relocation records so a later packer can embed them in a combined Flash App.
"""

from __future__ import annotations

import argparse
import json
from pathlib import Path

APP_HEADER_OFFSET = 334
RELOCATION_TABLE_OFFSET = 0x2A
EXPECTED_CODE_OFFSET = 0x46E
EXPECTED_DATA_OFFSET = 0x1738
EXPECTED_ENTRY_OFFSET = 0x46E
EXPECTED_CODE_SIZE = 4810
EXPECTED_RELOCATIONS = 182
MONITOR_JUMP_OFFSET = 0x1044
MONITOR_JUMP_BYTES = bytes((0xC3, 0x54, 0x01, 0x02))


def u24le(data: bytes, offset: int) -> int:
    return data[offset] | (data[offset + 1] << 8) | (data[offset + 2] << 16)


def emit_db(data: bytes) -> list[str]:
    lines = []
    for start in range(0, len(data), 16):
        chunk = data[start : start + 16]
        lines.append("db " + ", ".join(chr(36) + f"{value:02X}" for value in chunk))
    return lines


def extract(path: Path) -> tuple[bytes, list[dict[str, int]], dict[str, int]]:
    raw = path.read_bytes()
    if raw[:8] != b"**TIFL**":
        raise ValueError("Input is not a TI Flash App container (missing **TIFL**).")

    exe = raw.find(b"eZ8", APP_HEADER_OFFSET)
    if exe != APP_HEADER_OFFSET:
        raise ValueError(f"Expected embedded eZ8 header at {APP_HEADER_OFFSET}, found {exe}.")

    code_offset = u24le(raw, exe + 0x12)
    data_offset = u24le(raw, exe + 0x15)
    entry_offset = u24le(raw, exe + 0x1B)
    table_start = exe + RELOCATION_TABLE_OFFSET
    code_start = exe + code_offset
    code_size = data_offset - code_offset
    table_size = code_offset - RELOCATION_TABLE_OFFSET

    if (code_offset, data_offset, entry_offset) != (
        EXPECTED_CODE_OFFSET,
        EXPECTED_DATA_OFFSET,
        EXPECTED_ENTRY_OFFSET,
    ):
        raise ValueError(
            "Unexpected Hub executable layout: "
            f"code={code_offset:#x}, data={data_offset:#x}, entry={entry_offset:#x}."
        )
    if code_size != EXPECTED_CODE_SIZE:
        raise ValueError(f"Unexpected Hub code size: {code_size} bytes.")
    if table_size <= 0 or table_size % 6:
        raise ValueError(f"Invalid relocation table size: {table_size} bytes.")

    relocation_count = table_size // 6
    if relocation_count != EXPECTED_RELOCATIONS:
        raise ValueError(f"Expected {EXPECTED_RELOCATIONS} relocations, found {relocation_count}.")

    code = bytearray(raw[code_start : code_start + code_size])
    if len(code) != code_size:
        raise ValueError("Hub code segment is truncated.")
    if bytes(code[MONITOR_JUMP_OFFSET : MONITOR_JUMP_OFFSET + 4]) != MONITOR_JUMP_BYTES:
        raise ValueError("Hub monitor handoff bytes do not match the analyzed JP ti.Mon instruction.")

    relocations: list[dict[str, int]] = []
    for index in range(relocation_count):
        record = table_start + index * 6
        hole = u24le(raw, record)
        target = u24le(raw, record + 3)
        if hole + 3 > code_size:
            raise ValueError(f"Relocation {index} patch offset {hole:#x} is outside the code segment.")
        if target >= code_size:
            raise ValueError(f"Relocation {index} target {target:#x} is outside the code segment.")
        if code[hole : hole + 3] != b"\xff\xff\xff":
            raise ValueError(f"Relocation {index} placeholder at {hole:#x} is not FFFFFF.")
        relocations.append({"hole": hole, "target": target})

    if relocations[0] != {"hole": 0x0001, "target": 0x0EEF}:
        raise ValueError("First Hub relocation did not match the verified startup jump.")
    if relocations[1] != {"hole": 0x0005, "target": 0x0017}:
        raise ValueError("Second Hub relocation did not match the verified helper jump.")

    # Replace the original absolute JP ti.Mon operand with an app-relocatable
    # placeholder. The hybrid assembly adds the matching relocation pair.
    code[MONITOR_JUMP_OFFSET + 1 : MONITOR_JUMP_OFFSET + 4] = b"\xff\xff\xff"

    metadata = {
        "container_size": len(raw),
        "executable_header_offset": exe,
        "code_offset_in_executable": code_offset,
        "code_file_offset": code_start,
        "code_size": code_size,
        "entry_offset_in_executable": entry_offset,
        "relocation_table_file_offset": table_start,
        "relocation_count": relocation_count,
        "monitor_jump_code_offset": MONITOR_JUMP_OFFSET,
        "monitor_jump_operand_offset": MONITOR_JUMP_OFFSET + 1,
    }
    return bytes(code), relocations, metadata


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("input", type=Path)
    parser.add_argument("--out-dir", type=Path, default=Path("build/hybrid"))
    parser.add_argument("--verify-only", action="store_true")
    args = parser.parse_args()

    code, relocations, metadata = extract(args.input)
    print(json.dumps(metadata, indent=2))
    if args.verify_only:
        return

    args.out_dir.mkdir(parents=True, exist_ok=True)
    (args.out_dir / "hub_payload.bin").write_bytes(code)
    (args.out_dir / "hub_relocations.json").write_text(
        json.dumps(relocations, indent=2) + "\n", encoding="utf-8"
    )
    # Emit bytes around each relocation and invoke the assembler's own
    # @ez80.word macro at each patch site. That macro records app relocations.
    patches = [
        (item["hole"], "hub_payload + " + chr(36) + f"{item['target']:06X}")
        for item in relocations
    ]
    patches.append((metadata["monitor_jump_operand_offset"], "hybrid_hub_monitor_entry"))
    patches.sort(key=lambda item: item[0])

    payload_inc = ["; Generated from Hub_CE_5.4.0.0034.8ek. Do not edit."]
    cursor = 0
    for hole, target_expression in patches:
        if hole < cursor:
            raise ValueError(f"Overlapping Hub relocation at {hole:#x}.")
        payload_inc.extend(emit_db(code[cursor:hole]))
        payload_inc.append(f"@ez80.word {target_expression}")
        cursor = hole + 3
    payload_inc.extend(emit_db(code[cursor:]))
    (args.out_dir / "hub_payload.inc").write_text(
        "\n".join(payload_inc) + "\n", encoding="utf-8"
    )
    print(f"Wrote {args.out_dir / 'hub_payload.inc'}")


if __name__ == "__main__":
    main()
