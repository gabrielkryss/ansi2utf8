# ansi2utf8

**Convert legacy Windows-1252 (ANSI) encoded files to UTF-8 safely and efficiently.**

## 🧭 Motivation

This tool was built to help modernize legacy C++ codebases that use
Windows-1252 encoding by converting them to UTF-8, improving compatibility
with modern development tools and environments.

## 🚀 Features

- Detect file encoding using chardetng
- Convert files from Windows-1252 (or other ANSI variants) to UTF-8
- Supports both in-place conversion and copying to a new location
- Dry-run mode for safe previews
- Verbose logging for detailed diagnostics
- Recursive directory traversal

<!-- ## 📦 Installation -->
<!---->
<!-- ```bash -->
<!-- cargo install ansi2utf8 -->
<!-- ``` -->

## Usage

The tool supports three subcommands:

### 1. `ConvertOverwrite`

Convert files in-place by overwriting the original files.

```bash
ansi2utf8 convert-overwrite <input-path> [--dry-run] [--verbose]
```

- `<input-path>` Path to a file or directory to convert.
- `--dry-run` Show what would be done without making changes.
- `--verbose` Enable detailed logging.

### 2. ConvertCopy

Convert files and copy them to a new location.

```bash
ansi2utf8 convert-copy <input-path> --output <output-path> [--dry-run] [--verbose]
```

- `<input-path>` Path to a file or directory to convert.
- `--output` Destination directory for converted files.
- `--dry-run` Show what would be done without making changes.
- `--verbose` Enable detailed logging.

### 3. Scan

Scan files or directories to detect their encoding.

```bash
ansi2utf8 scan <input-path>
```

- `<input-path>` Path to a file or directory to scan.

## Notes

- Use the `scan` subcommand first to verify that files are encoded
in the expected ANSI variant (e.g., Windows-1252).
- Always run with `--dry-run` before actual conversion to preview changes.
- Use `convert-copy` if you want to preserve the original files.
- Enable `--verbose` for detailed logging during scanning or conversion.
- Make sure to back up your data before using `convert-overwrite`.

## LICENSE

MIT LICENSE
