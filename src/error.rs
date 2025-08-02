use derive_more::{Display, From};

/// Custom result type alias
pub type Result<T> = core::result::Result<T, Error>;
// pub type Error = Box<dyn std::error::Error>; // for early dev

/// Application error type
#[derive(Debug, From, Display)]
pub enum Error {
    // -- User input errors
    #[display("Input file does not exist or is not a file: {_0}")]
    InvalidInputPath(String),

    #[display("Output path is a directory, not a file: {_0}")]
    InvalidOutputPath(String),

    #[display("Output file already exists: {_0}. Use --force to overwrite.")]
    OutputExists(String),

    // -- Encoding-related
    #[display("Input file is not valid Windows-1252 encoding.")]
    InvalidEncoding,

    // -- I/O and system errors
    #[from]
    Io(std::io::Error),

    // -- Other
    #[display("Unexpected error: {_0}")]
    Other(String),
}

// region:    --- Error Boilerplate

impl std::error::Error for Error {}

// endregion: --- Error Boilerplate
