# CSV Encoding Guide

## Common Encoding Scenarios

### Japanese CSV Files

Most Japanese CSV files from business applications use one of:

| Encoding | When | BOM |
|----------|------|-----|
| `shift_jis` / `cp932` | Legacy systems, older Excel exports | No |
| `utf-8` | Modern systems | No |
| `utf-8-sig` | Excel-exported UTF-8 CSV | Yes (EF BB BF) |
| `euc-jp` | Unix/Linux legacy systems | No |

### Excel Compatibility

Excel on Windows opens CSV files assuming locale encoding (Shift_JIS in Japan).
To ensure Excel compatibility for Japanese text:

1. **Best**: Use `utf-8-sig` (UTF-8 with BOM) - `--bom` flag in csv_write.py
2. **Alternative**: Use `cp932` / `shift_jis` encoding

### Encoding Detection Priority

The `csv_read.py` script detects encoding in this order:
1. BOM markers (utf-8-sig, utf-16-le, utf-16-be)
2. UTF-8 (strict decode attempt)
3. Shift_JIS
4. EUC-JP
5. ISO-2022-JP
6. CP932
7. Latin-1 (fallback, always succeeds)

## Delimiter Detection

Auto-detected delimiters in priority order:
- `,` (CSV)
- `\t` (TSV)
- `;` (European CSV)
- `|` (pipe-delimited)

## Common Problems and Solutions

### Garbled Characters (Mojibake)

If `csv_read.py --info` shows garbled text, try forcing encoding:
```bash
python3 csv_read.py file.csv --encoding cp932
python3 csv_read.py file.csv --encoding shift_jis
```

### Misdetected Delimiter

If columns appear merged, force the delimiter:
```bash
python3 csv_read.py file.tsv --delimiter "\t"
```

### Mixed Line Endings

Python's csv module handles `\r\n`, `\n`, and `\r` automatically when `newline=""` is used in open().
