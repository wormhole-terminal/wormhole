use std::ffi::{CStr, OsStr};
use std::fs::Metadata;
use std::os::unix::ffi::OsStrExt as _;
use std::os::unix::fs::MetadataExt as _;
use std::path::PathBuf;

#[allow(unsafe_code)] // libc FFI; no arguments.
pub(crate) fn effective_uid() -> u32 {
    // SAFETY: geteuid takes nothing and cannot fail.
    unsafe { libc::geteuid() }
}

pub(crate) fn owner(meta: &Metadata) -> u32 {
    meta.uid()
}

/// The home folder the user database lists for `uid`; `None` when it has no such user or can't be asked.
#[allow(unsafe_code)] // libc FFI: the record and the buffer it points into are ours.
pub(crate) fn listed_home(uid: u32) -> Option<PathBuf> {
    let mut record = std::mem::MaybeUninit::<libc::passwd>::uninit();
    // A record is a few short strings (macOS asks for 4 KiB): one too long for this counts as not listed.
    let mut strings = [0u8; 16 * 1024];
    let mut found = std::ptr::null_mut();
    // SAFETY: every pointer is to a live local of the size given, and nothing keeps one after the call.
    let failed = unsafe {
        libc::getpwuid_r(uid, record.as_mut_ptr(), strings.as_mut_ptr().cast(), strings.len(), &mut found)
    };
    if failed != 0 || found.is_null() {
        return None;
    }
    // SAFETY: the call succeeded and found a record, so `found` is `record`, filled in, and `pw_dir` a
    // NUL-terminated string in `strings`, which is still alive.
    let home = unsafe { CStr::from_ptr((*found).pw_dir) };
    Some(PathBuf::from(OsStr::from_bytes(home.to_bytes())))
}
