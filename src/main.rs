mod error;

use chardetng::EncodingDetector;
use clap::{Parser, Subcommand};
use encoding_rs::Encoding;
use std::{
    fs,
    io::{self, Write},
    path::{Path, PathBuf},
};
use tracing::{debug, error, info, warn};
use walkdir::WalkDir;

use error::{Error, Result};

#[derive(Parser, Debug)]
#[command(name = "ansi2utf8", version, about = "Convert ANSI files to UTF-8")]
struct Cli {
    #[command(subcommand)]
    command: Commands,
}

#[derive(Subcommand, Debug)]
enum Commands {
    /// Convert files by overwriting them
    ConvertOverwrite {
        input: PathBuf,
        #[arg(long)]
        dry_run: bool,
        #[arg(long)]
        verbose: bool,
    },
    /// Convert files by copying them to a new location
    ConvertCopy {
        input: PathBuf,
        #[arg(short, long)]
        output: Option<PathBuf>,
        #[arg(long)]
        dry_run: bool,
        #[arg(long)]
        verbose: bool,
    },
    /// Scan files and detect encoding
    Scan { input: PathBuf },
}

fn main() -> Result<()> {
    let cli = Cli::parse();

    // Configure logging based on verbosity
    let verbose = match &cli.command {
        Commands::ConvertOverwrite { verbose, .. } => *verbose,
        Commands::ConvertCopy { verbose, .. } => *verbose,
        _ => false,
    };

    tracing_subscriber::fmt()
        .with_max_level(if verbose {
            tracing::Level::DEBUG
        } else {
            tracing::Level::INFO
        })
        .with_target(false)
        .init();

    match cli.command {
        Commands::ConvertOverwrite {
            input,
            dry_run,
            verbose,
        } => {
            if !confirm_conversion()? {
                info!("Conversion aborted by user.");
                return Ok(());
            }
            convert_path(&input, None, true, dry_run, verbose)?;
        }
        Commands::ConvertCopy {
            input,
            output,
            dry_run,
            verbose,
        } => {
            if !confirm_conversion()? {
                info!("Conversion aborted by user.");
                return Ok(());
            }
            convert_path(&input, output, false, dry_run, verbose)?;
        }
        Commands::Scan { input } => {
            scan_path(&input)?;
        }
    }

    Ok(())
}

/// Prompt user to confirm conversion
fn confirm_conversion() -> Result<bool> {
    print!(
        "Are you sure you want to convert? Use the scan subcommand to verify files are the expected ANSI variant (Y/n): "
    );
    io::stdout().flush().map_err(Error::from)?;
    let mut input = String::new();
    io::stdin().read_line(&mut input).map_err(Error::from)?;
    Ok(matches!(input.trim(), "Y" | "y" | ""))
}

/// Convert a file or directory from ANSI to UTF-8
fn convert_path(
    input: &Path,
    output: Option<PathBuf>,
    overwrite: bool,
    dry_run: bool,
    verbose: bool,
) -> Result<()> {
    if input.is_file() {
        let out_path = resolve_output_path(input, output.clone(), overwrite)?;
        convert_file(input, &out_path, overwrite, dry_run, verbose)?;
    } else if input.is_dir() {
        let base_output = output.unwrap_or_else(|| {
            let mut new_dir = input.to_path_buf();
            new_dir.set_file_name(format!(
                "{}_converted",
                input.file_name().unwrap_or_default().to_string_lossy()
            ));
            new_dir
        });

        for entry in WalkDir::new(input)
            .into_iter()
            .filter_map(|entry: walkdir::Result<_>| entry.ok())
        {
            if entry.file_type().is_file() {
                let rel_path = entry
                    .path()
                    .strip_prefix(input)
                    .map_err(|_| Error::Other("Failed to strip prefix".into()))?;
                let out_path = if overwrite {
                    entry.path().to_path_buf()
                } else {
                    base_output.join(rel_path)
                };

                if let Some(parent) = out_path.parent() {
                    if dry_run {
                        info!("Dry run: would create directory {}", parent.display());
                    } else {
                        fs::create_dir_all(parent).map_err(Error::from)?;
                    }
                }

                convert_file(entry.path(), &out_path, overwrite, dry_run, verbose)?;
            }
        }
    } else {
        return Err(Error::InvalidInputPath(input.display().to_string()));
    }

    Ok(())
}

/// Resolve output path based on overwrite and user input
fn resolve_output_path(input: &Path, output: Option<PathBuf>, overwrite: bool) -> Result<PathBuf> {
    if overwrite {
        Ok(input.to_path_buf())
    } else {
        output.ok_or_else(|| Error::InvalidOutputPath("Missing output path".into()))
    }
}

/// Convert a single file from ANSI to UTF-8
fn convert_file(
    input: &Path,
    output: &Path,
    overwrite: bool,
    dry_run: bool,
    verbose: bool,
) -> Result<()> {
    if verbose {
        debug!("Reading file: {}", input.display());
    }

    let bytes = fs::read(input).map_err(|e| {
        error!("Failed to read file {}: {}", input.display(), e);
        Error::from(e)
    })?;

    let mut detector = EncodingDetector::new();
    detector.feed(&bytes, true);
    let encoding = detector.guess(None, true);

    if verbose {
        debug!(
            "Detected encoding for {}: {}",
            input.display(),
            encoding.name()
        );
    }

    let (decoded, _, had_errors) = encoding.decode(&bytes);

    if had_errors {
        warn!("Decoding errors in file: {}", input.display());
        return Err(Error::InvalidEncoding);
    }

    if output.exists() && !overwrite {
        warn!("Output file exists: {}", output.display());
        return Err(Error::OutputExists(output.display().to_string()));
    }

    if dry_run {
        info!(
            "Dry run: would write converted file to {}",
            output.display()
        );
    } else {
        fs::write(output, decoded.as_bytes()).map_err(|e| {
            error!("Failed to write file {}: {}", output.display(), e);
            Error::from(e)
        })?;
        info!("Converted file written to {}", output.display());
    }

    Ok(())
}

/// Scan a file or directory and print detected encoding
fn scan_path(input: &Path) -> Result<()> {
    if input.is_file() {
        scan_file(input)?;
    } else if input.is_dir() {
        for entry in WalkDir::new(input)
            .into_iter()
            .filter_map(|entry: walkdir::Result<_>| entry.ok())
        {
            if entry.file_type().is_file() {
                scan_file(entry.path())?;
            }
        }
    } else {
        return Err(Error::InvalidInputPath(input.display().to_string()));
    }

    Ok(())
}

/// Scan a single file and print detected encoding
fn scan_file(path: &Path) -> Result<()> {
    let bytes = fs::read(path).map_err(|e| {
        error!("Failed to read file {}: {}", path.display(), e);
        Error::from(e)
    })?;

    let mut detector = EncodingDetector::new();
    detector.feed(&bytes, true);
    let encoding: &'static Encoding = detector.guess(None, true);

    info!("{}: Detected encoding: {}", path.display(), encoding.name());

    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::fs;
    use std::io::Write;
    use std::path::PathBuf;
    // use tempfile::tempdir;

    /// Helper to get a test file path from test_data/
    fn test_file(name: &str) -> PathBuf {
        PathBuf::from("test_data").join(name)
    }

    #[test]
    fn test_scan_file_detects_windows1252() {
        let path = test_file("ansi_w1252_example.txt");
        let result = scan_file(&path);
        assert!(result.is_ok(), "Scan should succeed");
    }

    #[test]
    fn test_convert_file_dry_run_does_not_write() {
        let input = test_file("ansi_w1252_example.txt");
        let output = PathBuf::from("test_data/should_not_exist.txt");

        // Ensure the output file doesn't exist before the test
        if output.exists() {
            fs::remove_file(&output).unwrap();
        }

        let result = convert_file(&input, &output, false, true, true);
        assert!(result.is_ok(), "Dry run conversion should succeed");
        assert!(!output.exists(), "Dry run should not create output file");
    }

    #[test]
    fn test_confirm_conversion_accepts_y() {
        use std::io::Write;

        let input = b"y\n";
        let mut stdin_mock = input.as_slice();
        let mut output = Vec::new();

        // Temporarily replace stdin and stdout
        let result = {
            let _ = std::io::set_output_capture(Some(Box::new(&mut output)));
            let _ = std::io::set_input_capture(Some(Box::new(&mut stdin_mock)));
            confirm_conversion()
        };

        assert_eq!(result.unwrap(), true);
    }

    #[test]
    fn test_convert_file_to_utf8_real() {
        let input = copy_test_file("ansi_w1252_example.txt");
        let output = input.with_extension("utf8.txt");

        let result = convert_file(&input, &output, false, false, true);
        assert!(result.is_ok());
        assert!(output.exists(), "Output file should be created");

        let content = fs::read_to_string(&output).expect("Failed to read output");
        assert!(content.contains("ANSI"), "Expected content in UTF-8 output");
    }
}
