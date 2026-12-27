use std::fs::File;
use std::io;

pub(crate) fn sync_in_order(file: &File) -> io::Result<()> {
    file.sync_all()
}
