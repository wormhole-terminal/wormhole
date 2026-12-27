use std::fs::File;
use std::io;
use std::os::fd::AsRawFd as _;

/// `F_BARRIERFSYNC`: `fsync` plus a barrier, so the drive may not put later writes before these. `File::sync_all`
/// is `F_FULLFSYNC`, which waits for the drive to empty its whole cache, everyone else's writes included.
#[allow(unsafe_code)] // libc FFI: one call on a descriptor the borrow keeps open.
pub(crate) fn sync_in_order(file: &File) -> io::Result<()> {
    // SAFETY: the command takes the descriptor of an open file and no argument.
    if unsafe { libc::fcntl(file.as_raw_fd(), libc::F_BARRIERFSYNC) } != -1 {
        return Ok(());
    }
    // Not every file system has it (network volumes): the full flush, as before.
    file.sync_all()
}
