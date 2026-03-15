#!/usr/bin/env python3
"""Read and inspect CSV/TSV files with encoding detection and structure analysis.

Usage:
    python3 csv_read.py <file_path> [--head N] [--encoding ENCODING] [--delimiter DELIM] [--info]

Options:
    --head N         Show first N rows (default: 20)
    --encoding ENC   Force encoding (default: auto-detect)
    --delimiter D    Force delimiter (',' or '\\t' or ';' etc. default: auto-detect)
    --info           Show file structure info only (column names, types, row count)
    --search TERM    Search for rows containing TERM in any column
    --column COL     Filter output to specific column name(s), comma-separated
"""

import argparse
import csv
import io
import json
import os
import sys


def detect_encoding(file_path: str) -> str:
    """Detect file encoding by reading BOM or trying common encodings."""
    with open(file_path, "rb") as f:
        raw = f.read(min(os.path.getsize(file_path), 65536))

    # Check BOM
    if raw.startswith(b"\xef\xbb\xbf"):
        return "utf-8-sig"
    if raw.startswith(b"\xff\xfe"):
        return "utf-16-le"
    if raw.startswith(b"\xfe\xff"):
        return "utf-16-be"

    # Try encodings in order
    for enc in ["utf-8", "shift_jis", "euc-jp", "iso-2022-jp", "cp932", "latin-1"]:
        try:
            raw.decode(enc)
            return enc
        except (UnicodeDecodeError, UnicodeError):
            continue

    return "utf-8"


def detect_delimiter(sample: str) -> str:
    """Detect delimiter from file content sample."""
    sniffer = csv.Sniffer()
    try:
        dialect = sniffer.sniff(sample, delimiters=",\t;|")
        return dialect.delimiter
    except csv.Error:
        # Fallback: count occurrences
        for delim in [",", "\t", ";", "|"]:
            if delim in sample:
                return delim
        return ","


def infer_column_type(values: list) -> str:
    """Infer column type from sample values."""
    non_empty = [v for v in values if v.strip()]
    if not non_empty:
        return "empty"

    int_count = 0
    float_count = 0
    for v in non_empty:
        try:
            int(v)
            int_count += 1
            continue
        except ValueError:
            pass
        try:
            float(v)
            float_count += 1
        except ValueError:
            pass

    total = len(non_empty)
    if int_count == total:
        return "integer"
    if (int_count + float_count) == total:
        return "float"
    return "string"


def main():
    parser = argparse.ArgumentParser(description="Read and inspect CSV/TSV files")
    parser.add_argument("file_path", help="Path to the CSV/TSV file")
    parser.add_argument("--head", type=int, default=20, help="Number of rows to show")
    parser.add_argument("--encoding", default=None, help="Force encoding")
    parser.add_argument("--delimiter", default=None, help="Force delimiter")
    parser.add_argument("--info", action="store_true", help="Show structure info only")
    parser.add_argument("--search", default=None, help="Search for rows containing term")
    parser.add_argument("--column", default=None, help="Filter to specific columns (comma-separated)")
    args = parser.parse_args()

    if not os.path.exists(args.file_path):
        print(f"Error: File not found: {args.file_path}", file=sys.stderr)
        sys.exit(1)

    # Detect encoding
    encoding = args.encoding or detect_encoding(args.file_path)

    # Read file
    with open(args.file_path, "r", encoding=encoding, errors="replace") as f:
        content = f.read()

    # Detect delimiter
    delimiter = args.delimiter or detect_delimiter(content[:4096])
    if delimiter == "\\t":
        delimiter = "\t"

    # Parse CSV
    reader = csv.reader(io.StringIO(content), delimiter=delimiter)
    rows = list(reader)

    if not rows:
        print("Error: File is empty", file=sys.stderr)
        sys.exit(1)

    headers = rows[0]
    data_rows = rows[1:]

    # Column filter
    col_indices = None
    if args.column:
        col_names = [c.strip() for c in args.column.split(",")]
        col_indices = []
        for cn in col_names:
            try:
                idx = headers.index(cn)
                col_indices.append(idx)
            except ValueError:
                print(f"Warning: Column '{cn}' not found", file=sys.stderr)

    if args.info:
        # Structure info mode
        info = {
            "file": args.file_path,
            "encoding": encoding,
            "delimiter": repr(delimiter),
            "total_rows": len(data_rows),
            "total_columns": len(headers),
            "columns": [],
        }
        sample_size = min(100, len(data_rows))
        for i, header in enumerate(headers):
            sample_values = [r[i] for r in data_rows[:sample_size] if i < len(r)]
            non_empty = sum(1 for v in sample_values if v.strip())
            col_info = {
                "index": i,
                "name": header,
                "type": infer_column_type(sample_values),
                "non_empty_rate": f"{non_empty}/{sample_size}" if sample_size > 0 else "N/A",
                "sample_values": sample_values[:3],
            }
            info["columns"].append(col_info)

        print(json.dumps(info, indent=2, ensure_ascii=False))
        return

    # Search mode
    if args.search:
        term = args.search.lower()
        matched = [r for r in data_rows if any(term in cell.lower() for cell in r)]
        print(f"Search: '{args.search}' - {len(matched)} matches found")
        print(delimiter.join(headers))
        for row in matched[: args.head]:
            if col_indices:
                row = [row[i] for i in col_indices if i < len(row)]
            print(delimiter.join(row))
        return

    # Display mode
    display_headers = headers
    if col_indices:
        display_headers = [headers[i] for i in col_indices]

    print(f"[{args.file_path}] encoding={encoding} delimiter={repr(delimiter)} rows={len(data_rows)} cols={len(headers)}")
    print(delimiter.join(display_headers))
    print("-" * 80)

    for row in data_rows[: args.head]:
        if col_indices:
            row = [row[i] for i in col_indices if i < len(row)]
        print(delimiter.join(row))

    if len(data_rows) > args.head:
        print(f"... ({len(data_rows) - args.head} more rows)")


if __name__ == "__main__":
    main()
