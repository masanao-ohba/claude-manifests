#!/usr/bin/env python3
"""Write and transform CSV/TSV files with encoding and format control.

Usage:
    python3 csv_write.py <output_path> --json <json_data> [options]
    python3 csv_write.py <output_path> --from <input_path> [options]

Modes:
    --json DATA      Write CSV from JSON array of objects or array of arrays
    --from PATH      Convert/transform an existing CSV file

Options:
    --encoding ENC   Output encoding (default: utf-8)
    --delimiter D    Output delimiter (default: ',')
    --bom            Add BOM for Excel compatibility (utf-8-sig)
    --tsv            Shorthand for --delimiter '\\t' with .tsv extension
    --sort COL       Sort by column name
    --sort-desc COL  Sort by column name descending
    --filter EXPR    Filter rows: 'column==value' or 'column!=value' or 'column~=regex'
    --select COLS    Select specific columns (comma-separated names)
    --rename OLD=NEW Rename a column (can be repeated)
    --dedupe COL     Remove duplicate rows based on column
    --no-header      Omit header row in output
"""

import argparse
import csv
import io
import json
import os
import re
import sys

# Reuse detect_encoding from csv_read
sys.path.insert(0, os.path.dirname(__file__))
from csv_read import detect_delimiter, detect_encoding


def parse_filter(expr: str):
    """Parse a filter expression like 'col==val', 'col!=val', 'col~=regex'."""
    for op in ["~=", "!=", "=="]:
        if op in expr:
            col, val = expr.split(op, 1)
            return col.strip(), op, val.strip()
    raise ValueError(f"Invalid filter expression: {expr}. Use ==, !=, or ~=")


def apply_filter(rows: list, headers: list, expr: str) -> list:
    """Filter rows based on expression."""
    col, op, val = parse_filter(expr)
    try:
        col_idx = headers.index(col)
    except ValueError:
        print(f"Warning: Filter column '{col}' not found", file=sys.stderr)
        return rows

    result = []
    for row in rows:
        cell = row[col_idx] if col_idx < len(row) else ""
        if op == "==" and cell == val:
            result.append(row)
        elif op == "!=" and cell != val:
            result.append(row)
        elif op == "~=" and re.search(val, cell):
            result.append(row)
    return result


def main():
    parser = argparse.ArgumentParser(description="Write and transform CSV/TSV files")
    parser.add_argument("output_path", help="Output file path")
    parser.add_argument("--json", default=None, help="JSON data (array of objects or arrays)")
    parser.add_argument("--json-file", default=None, help="Path to JSON file")
    parser.add_argument("--from", dest="from_path", default=None, help="Input CSV to transform")
    parser.add_argument("--encoding", default="utf-8", help="Output encoding")
    parser.add_argument("--delimiter", default=",", help="Output delimiter")
    parser.add_argument("--bom", action="store_true", help="Add UTF-8 BOM")
    parser.add_argument("--tsv", action="store_true", help="Output as TSV")
    parser.add_argument("--sort", default=None, help="Sort by column")
    parser.add_argument("--sort-desc", default=None, help="Sort descending by column")
    parser.add_argument("--filter", action="append", default=[], help="Filter expression")
    parser.add_argument("--select", default=None, help="Select columns (comma-separated)")
    parser.add_argument("--rename", action="append", default=[], help="Rename column OLD=NEW")
    parser.add_argument("--dedupe", default=None, help="Deduplicate by column")
    parser.add_argument("--no-header", action="store_true", help="Omit header")
    args = parser.parse_args()

    if args.tsv:
        args.delimiter = "\t"
    if args.delimiter == "\\t":
        args.delimiter = "\t"

    encoding = "utf-8-sig" if args.bom else args.encoding

    # Load data
    headers = []
    data_rows = []

    if args.json or args.json_file:
        # JSON input
        if args.json_file:
            with open(args.json_file, "r", encoding="utf-8") as f:
                data = json.load(f)
        else:
            data = json.loads(args.json)

        if not data:
            print("Error: Empty JSON data", file=sys.stderr)
            sys.exit(1)

        if isinstance(data[0], dict):
            # Array of objects
            headers = list(data[0].keys())
            for obj in data:
                for k in obj.keys():
                    if k not in headers:
                        headers.append(k)
            data_rows = [[str(obj.get(h, "")) for h in headers] for obj in data]
        else:
            # Array of arrays - first row is headers
            headers = [str(h) for h in data[0]]
            data_rows = [[str(c) for c in row] for row in data[1:]]

    elif args.from_path:
        # Transform existing CSV
        src_encoding = detect_encoding(args.from_path)
        with open(args.from_path, "r", encoding=src_encoding, errors="replace") as f:
            content = f.read()
        src_delimiter = detect_delimiter(content[:4096])
        reader = csv.reader(io.StringIO(content), delimiter=src_delimiter)
        rows = list(reader)
        if rows:
            headers = rows[0]
            data_rows = rows[1:]
    else:
        print("Error: Provide --json, --json-file, or --from", file=sys.stderr)
        sys.exit(1)

    # Apply transformations
    # Filter
    for flt in args.filter:
        data_rows = apply_filter(data_rows, headers, flt)

    # Sort
    sort_col = args.sort or args.sort_desc
    if sort_col:
        try:
            sort_idx = headers.index(sort_col)
            reverse = args.sort_desc is not None
            data_rows.sort(key=lambda r: r[sort_idx] if sort_idx < len(r) else "", reverse=reverse)
        except ValueError:
            print(f"Warning: Sort column '{sort_col}' not found", file=sys.stderr)

    # Deduplicate
    if args.dedupe:
        try:
            dedupe_idx = headers.index(args.dedupe)
            seen = set()
            unique_rows = []
            for row in data_rows:
                key = row[dedupe_idx] if dedupe_idx < len(row) else ""
                if key not in seen:
                    seen.add(key)
                    unique_rows.append(row)
            data_rows = unique_rows
        except ValueError:
            print(f"Warning: Dedupe column '{args.dedupe}' not found", file=sys.stderr)

    # Rename columns
    for rename_expr in args.rename:
        old, new = rename_expr.split("=", 1)
        try:
            idx = headers.index(old.strip())
            headers[idx] = new.strip()
        except ValueError:
            print(f"Warning: Rename column '{old}' not found", file=sys.stderr)

    # Select columns
    if args.select:
        col_names = [c.strip() for c in args.select.split(",")]
        col_indices = []
        for cn in col_names:
            try:
                col_indices.append(headers.index(cn))
            except ValueError:
                print(f"Warning: Select column '{cn}' not found", file=sys.stderr)
        headers = [headers[i] for i in col_indices]
        data_rows = [[r[i] for i in col_indices if i < len(r)] for r in data_rows]

    # Write output
    os.makedirs(os.path.dirname(os.path.abspath(args.output_path)), exist_ok=True)

    with open(args.output_path, "w", encoding=encoding, newline="") as f:
        writer = csv.writer(f, delimiter=args.delimiter)
        if not args.no_header:
            writer.writerow(headers)
        writer.writerows(data_rows)

    print(f"Written: {args.output_path} ({len(data_rows)} rows, {len(headers)} columns, encoding={encoding})")


if __name__ == "__main__":
    main()
