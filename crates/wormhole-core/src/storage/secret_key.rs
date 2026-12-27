//! A secret key an area of the app keeps for itself, and where it lives.
//!
//! The saved terminal text (`store::saved_text`) seals its records with one, the Probes' approvals
//! (`probe::approval`) with another. What differs between them is a [`Purpose`] (the Keychain item's
//! service, the development key file's name, the words of an error); where the key is kept, and how,
//! is the same, and is written once here:
//!
//! - A release build keeps it in the login Keychain, as a generic password, under an account the
//!   caller chooses (a random id, see [`random_id`]: never a path, which would name the user). The app
//!   that made it reads it without a prompt; another program running as the user gets one.
//! - A development build (debug assertions, or the `dev-key` feature that devctl builds turn on:
//!   `cargo run`, `scripts/dev.sh`, devctl instances, release-profile dev builds) and every test build
//!   (`cargo test --release` too: core's by `cfg!(test)`, the app's by the feature its dev-dependency
//!   turns on) never touches the Keychain: a rebuilt binary would ask for it again
//!   after every build, and an isolated instance or a test must not reach the user's. It keeps the key
//!   in a file beside what it protects (one per account, in a folder, when [`Purpose::dev_key_per_account`]),
//!   which protects nothing and says so in its name, and never in the real data folder; a release
//!   build deletes such a file it finds.
//! - The Swift app's beta is an app of its own beside 1.x ([`Place`]): its items carry its own name, so it never
//!   looks at one of 1.x's, and it never shows a Keychain dialog. What would have asked fails, and what the key
//!   protects is not kept. A copy of it on a scratch data folder or a scratch home keeps its keys in a file, as a
//!   development build does: a home without a Keychain is what the system asks about first.
//!
//! Reading a key may block, or in 1.x show the system's prompt (a locked Keychain): call these off the main
//! thread.

use std::path::{Path, PathBuf};

use anyhow::{Context as _, Result, anyhow, bail};
use ring::rand::{SecureRandom, SystemRandom};
use zeroize::Zeroizing;

use crate::platform::keychain;
use crate::platform::paths;
use crate::platform::user::UserId;
use crate::storage::paths::{BETA_DIR_NAME, SWIFT_DEV_DIR_PREFIX, data_dir};

/// The key's length: 256 bits.
pub(crate) const KEY_LEN: usize = 32;

/// A secret key. Wiped when dropped; the copy the Keychain call makes (`CFData`) and any expanded key
/// a cipher or MAC builds from it are not: both live only in this process's memory.
pub(crate) type Key = Zeroizing<[u8; KEY_LEN]>;

/// What one kind of key is called and where it is kept.
pub(crate) struct Purpose {
    /// The words of its errors and log lines, `saved text key`.
    pub(crate) what: &'static str,
    /// What a development build refuses to keep in the real data folder, for the same error.
    pub(crate) keeps: &'static str,
    /// The Keychain item's service, after the name of the app it belongs to ([`Place::Keychain`]).
    pub(crate) keychain_item: &'static str,
    /// The development build's key file, in the folder of what the key protects. For testing only.
    pub(crate) dev_key_file: &'static str,
    /// Whether each account has a key of its own in a development build too: then `dev_key_file` is a
    /// folder with one file per account, so deleting one account's key leaves the others.
    pub(crate) dev_key_per_account: bool,
}

/// A development build was asked for a key in the real data folder, where it keeps none: not the
/// Keychain's doing, and set right by `WORMHOLE_DATA_DIR`.
#[derive(Debug)]
pub(crate) struct InRealDataFolder {
    keeps: &'static str,
}

impl std::fmt::Display for InRealDataFolder {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        write!(
            f,
            "a development build keeps no {} in the real data folder (set WORMHOLE_DATA_DIR)",
            self.keeps
        )
    }
}

impl std::error::Error for InRealDataFolder {}

/// A fresh random key.
pub(crate) fn new_key() -> Result<Key> {
    let mut key = Zeroizing::new([0u8; KEY_LEN]);
    SystemRandom::new().fill(key.as_mut()).map_err(|_| anyhow!("the system has no random numbers"))?;
    Ok(key)
}

/// 128 random bits as hex: a key's account, which says nothing about the user or the folder.
pub(crate) fn random_id() -> Result<String> {
    let mut bytes = [0u8; 16];
    SystemRandom::new().fill(&mut bytes).map_err(|_| anyhow!("the system has no random numbers"))?;
    Ok(bytes.iter().map(|b| format!("{b:02x}")).collect())
}

/// Whether `text` has the shape [`random_id`] makes: what a stored account must look like before it
/// is used as a Keychain account.
pub(crate) fn is_random_id(text: &str) -> bool {
    text.len() == 32 && text.bytes().all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b))
}

/// Whether this build keeps its keys in a file instead of the Keychain: a debug build, one with the
/// `dev-key` feature (devctl builds, release-profile dev builds, the app's tests), or core's own test
/// build, which must never reach the user's Keychain even when built with `--release`.
pub(crate) fn uses_dev_key() -> bool {
    cfg!(debug_assertions) || cfg!(feature = "dev-key") || cfg!(test)
}

/// Where this process keeps its keys.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum Place {
    /// A file beside what the key protects.
    File,
    /// The login Keychain, in items named after `app`. `asks`: whether the system may show its dialogs.
    Keychain { app: &'static str, asks: bool },
}

impl Place {
    fn current() -> Self {
        let own_home = paths::home().is_some_and(|home| UserId::current().listed_home() == Some(home));
        Self::of(uses_dev_key(), &data_dir(), own_home)
    }

    /// The rule: `dev_key` is [`uses_dev_key`], `data_dir` the data folder, whose name says which app this is,
    /// and `own_home` whether the home is the user's own and not a scratch one.
    fn of(dev_key: bool, data_dir: &Path, own_home: bool) -> Self {
        let name = data_dir.file_name().and_then(|name| name.to_str()).unwrap_or_default();
        if dev_key || name.starts_with(SWIFT_DEV_DIR_PREFIX) {
            return Self::File;
        }
        match name {
            BETA_DIR_NAME if own_home => Self::Keychain { app: BETA_DIR_NAME, asks: false },
            BETA_DIR_NAME => Self::File,
            _ => Self::Keychain { app: "Wormhole", asks: true },
        }
    }
}

/// Whether this process keeps its keys in files: one left by another build is then in use, not a stray.
pub(crate) fn keeps_files() -> bool {
    Place::current() == Place::File
}

/// The Keychain items' service for `purpose`, with the system's dialogs off where this app shows none.
fn service(purpose: &Purpose, app: &str, asks: bool) -> Result<String> {
    if !asks {
        keychain::never_ask().context("turning the Keychain's dialogs off")?;
    }
    Ok(format!("{app} {}", purpose.keychain_item))
}

/// The key of `purpose` kept under `account` (Keychain) or in `dir` (development build), made on
/// first use.
pub(crate) fn open(purpose: &Purpose, dir: &Path, account: &str) -> Result<Key> {
    match Place::current() {
        Place::File => dev_key_file(purpose, dir, account),
        Place::Keychain { app, asks } => keychain_key(purpose, &service(purpose, app, asks)?, account),
    }
}

/// The same key, but never made: `None` when there is none. For checking something against it,
/// where a key that isn't there yet means there is nothing to check, and a read must not leave items
/// behind in the user's Keychain for any account a file names.
pub(crate) fn find(purpose: &Purpose, dir: &Path, account: &str) -> Result<Option<Key>> {
    match Place::current() {
        Place::File => find_dev_key_file(purpose, dir, account),
        Place::Keychain { app, asks } => find_keychain(purpose, &service(purpose, app, asks)?, account),
    }
}

/// Throw the key away.
pub(crate) fn forget(purpose: &Purpose, dir: &Path, account: &str) -> Result<()> {
    match Place::current() {
        Place::File => forget_dev_key_file(purpose, dir, account),
        Place::Keychain { app, asks } => forget_keychain(purpose, &service(purpose, app, asks)?, account),
    }
}

/// The key kept under `account` in the login Keychain, made there on first use.
fn keychain_key(purpose: &Purpose, service: &str, account: &str) -> Result<Key> {
    match find_keychain(purpose, service, account) {
        Ok(Some(key)) => Ok(key),
        Ok(None) => {
            let key = new_key()?;
            match keychain::add(service, account, key.as_ref()) {
                Ok(()) => {
                    tracing::info!("made a {} in the Keychain", purpose.what);
                    Ok(key)
                }
                // Made by someone else in between: theirs is the one, never overwritten.
                Err(err) if err.kind() == std::io::ErrorKind::AlreadyExists => {
                    find_keychain(purpose, service, account)?
                        .with_context(|| format!("the Keychain has a {} that can't be read", purpose.what))
                }
                Err(err) => bail!("keeping a new {} in the Keychain: {err}", purpose.what),
            }
        }
        Err(err) => Err(err),
    }
}

fn find_keychain(purpose: &Purpose, service: &str, account: &str) -> Result<Option<Key>> {
    match keychain::find(service, account) {
        Ok(Some(found)) => to_key(found.as_slice(), &format!("the Keychain's {}", purpose.what)).map(Some),
        Ok(None) => Ok(None),
        // Denied, cancelled, a locked Keychain.
        Err(err) => bail!("reading the {} from the Keychain: {err}", purpose.what),
    }
}

fn forget_keychain(purpose: &Purpose, service: &str, account: &str) -> Result<()> {
    keychain::delete(service, account).map_err(|err| anyhow!("deleting the {}: {err}", purpose.what))
}

fn to_key(bytes: &[u8], what: &str) -> Result<Key> {
    if bytes.len() != KEY_LEN {
        bail!("{what} has {} bytes, not {KEY_LEN}", bytes.len());
    }
    let mut key = Key::new([0; KEY_LEN]);
    key.copy_from_slice(bytes);
    Ok(key)
}

/// The real data folder (the one without `WORMHOLE_DATA_DIR`).
fn real_data_dir() -> Option<PathBuf> {
    paths::data_base().map(|base| base.join(crate::storage::paths::data_dir_name()))
}

/// Whether `dir` is the real data folder or inside it.
fn in_real_data_dir(dir: &Path) -> bool {
    let Some(real) = real_data_dir() else { return false };
    let canonical = |path: &Path| path.canonicalize().unwrap_or_else(|_| path.to_path_buf());
    canonical(dir).starts_with(canonical(&real))
}

/// Where a development build keeps the key of `purpose` and `account` in `dir`.
fn dev_key_path(purpose: &Purpose, dir: &Path, account: &str) -> Result<PathBuf> {
    if !purpose.dev_key_per_account {
        return Ok(dir.join(purpose.dev_key_file));
    }
    // The account becomes a file name: only the shape `random_id` makes is let through.
    if !is_random_id(account) {
        bail!("{account:?} is not an account a {} is kept under", purpose.what);
    }
    Ok(dir.join(purpose.dev_key_file).join(account))
}

/// The development build's key file of `purpose` in `dir` (owner-only), if it is there. None is
/// kept in the real data folder, where a key beside what it protects would leave the user's data open.
fn find_dev_key_file(purpose: &Purpose, dir: &Path, account: &str) -> Result<Option<Key>> {
    refuse_real_data_dir(purpose, dir)?;
    let path = dev_key_path(purpose, dir, account)?;
    match crate::storage::files::read_capped(&path, 64, crate::storage::files::LinkPolicy::Follow) {
        Ok(found) => to_key(Zeroizing::new(found).as_slice(), &path.display().to_string()).map(Some),
        Err(err) if err.kind() == std::io::ErrorKind::NotFound => Ok(None),
        Err(err) => Err(err).with_context(|| format!("reading {}", path.display())),
    }
}

/// [`find_dev_key_file`], made on first use.
fn dev_key_file(purpose: &Purpose, dir: &Path, account: &str) -> Result<Key> {
    if let Some(key) = find_dev_key_file(purpose, dir, account)? {
        return Ok(key);
    }
    let path = dev_key_path(purpose, dir, account)?;
    if purpose.dev_key_per_account {
        let folder = dir.join(purpose.dev_key_file);
        crate::storage::files::create_dir_all_private(&folder)
            .with_context(|| format!("making {}", folder.display()))?;
    }
    let key = new_key()?;
    crate::storage::files::write_atomic(&path, key.as_ref(), crate::storage::files::LinkPolicy::Follow)
        .with_context(|| format!("writing {}", path.display()))?;
    Ok(key)
}

fn refuse_real_data_dir(purpose: &Purpose, dir: &Path) -> Result<()> {
    if in_real_data_dir(dir) {
        return Err(InRealDataFolder { keeps: purpose.keeps }.into());
    }
    Ok(())
}

fn forget_dev_key_file(purpose: &Purpose, dir: &Path, account: &str) -> Result<()> {
    remove_if_there(&dev_key_path(purpose, dir, account)?)
}

/// A release build removes a development key file it finds beside what it protects (one a
/// development build left there): it protects nothing.
pub(crate) fn remove_stray_dev_key(purpose: &Purpose, dir: &Path) {
    let path = dir.join(purpose.dev_key_file);
    let removed = if purpose.dev_key_per_account {
        // `remove_dir_all` removes a link planted at the name, never what it points to.
        match std::fs::remove_dir_all(&path) {
            Err(err) if err.kind() != std::io::ErrorKind::NotFound => {
                Err(err).with_context(|| format!("removing {}", path.display()))
            }
            _ => Ok(()),
        }
    } else {
        remove_if_there(&path)
    };
    if let Err(err) = removed {
        tracing::warn!("{err:#}");
    }
}

fn remove_if_there(path: &Path) -> Result<()> {
    match std::fs::remove_file(path) {
        Err(err) if err.kind() != std::io::ErrorKind::NotFound => {
            Err(err).with_context(|| format!("removing {}", path.display()))
        }
        _ => Ok(()),
    }
}

#[cfg(test)]
mod tests {
    use std::path::Path;

    use super::{
        InRealDataFolder, Place, Purpose, dev_key_file, find, forget, is_random_id, random_id, real_data_dir,
        remove_stray_dev_key, service, uses_dev_key,
    };

    const PURPOSE: Purpose = Purpose {
        what: "test key",
        keeps: "test data",
        keychain_item: "test key (never made)",
        dev_key_file: "test-key.dev-only",
        dev_key_per_account: false,
    };

    const PER_ACCOUNT: Purpose =
        Purpose { dev_key_file: "test-keys.dev-only", dev_key_per_account: true, ..PURPOSE };

    #[test]
    fn a_test_build_never_reaches_the_keychain() {
        assert!(uses_dev_key(), "not even one built with --release");
    }

    /// (development build, data folder's name, the user's own home) and where the keys are.
    #[test]
    fn each_app_has_a_place_of_its_own_and_a_test_copy_never_reaches_the_keychain() {
        let release = Place::Keychain { app: "Wormhole", asks: true };
        let beta = Place::Keychain { app: "Wormhole Beta", asks: false };
        let rows = [
            (false, "Wormhole", true, release),
            // A 1.x run with a folder of its own (`WORMHOLE_DATA_DIR`) is 1.x, as it always was.
            (false, "elsewhere", true, release),
            (false, "Wormhole Beta", true, beta),
            // The shipped beta driven by a test: on a scratch folder, or in a scratch home.
            (false, "Wormhole-swift-check", true, Place::File),
            (false, "Wormhole-swift-check", false, Place::File),
            (false, "Wormhole Beta", false, Place::File),
            (true, "Wormhole", true, Place::File),
            (true, "Wormhole Beta", true, Place::File),
        ];
        for (dev_key, name, own_home, place) in rows {
            let dir = Path::new("/Users/someone/Library/Application Support").join(name);
            assert_eq!(Place::of(dev_key, &dir, own_home), place, "{dev_key} {name} {own_home}");
        }
    }

    /// 1.x's names are in people's Keychains: another spelling would lose their saved text. The beta's are
    /// never one of them.
    #[test]
    fn the_items_are_named_after_their_app() {
        let text = Purpose { keychain_item: "saved terminal text", ..PURPOSE };
        assert_eq!(service(&text, "Wormhole", true).expect("a name"), "Wormhole saved terminal text");
        assert_eq!(
            service(&text, "Wormhole Beta", true).expect("a name"),
            "Wormhole Beta saved terminal text"
        );
    }

    #[test]
    fn a_development_build_keeps_no_key_in_the_real_data_folder() {
        let Some(real) = real_data_dir() else { return };
        // Only asked, never written: the check comes before anything touches the folder.
        let err = dev_key_file(&PURPOSE, &real.join("profiles").join("some-profile"), "unused")
            .expect_err("refused");
        assert!(err.downcast_ref::<InRealDataFolder>().is_some(), "{err:#}");
        assert!(format!("{err:#}").contains("real data folder"), "{err:#}");
    }

    #[test]
    fn a_key_per_account_is_its_own_file_and_forgetting_one_leaves_the_others() {
        let dir = tempfile::tempdir().expect("tempdir");
        let (one, two) = (random_id().expect("id"), random_id().expect("id"));
        let first = dev_key_file(&PER_ACCOUNT, dir.path(), &one).expect("made");
        let second = dev_key_file(&PER_ACCOUNT, dir.path(), &two).expect("made");
        assert_ne!(*first, *second);
        assert_eq!(find(&PER_ACCOUNT, dir.path(), &one).expect("read").as_deref(), Some(&*first));
        forget(&PER_ACCOUNT, dir.path(), &one).expect("forgotten");
        assert!(find(&PER_ACCOUNT, dir.path(), &one).expect("read").is_none());
        assert_eq!(find(&PER_ACCOUNT, dir.path(), &two).expect("read").as_deref(), Some(&*second));
        // An account is a file name only in the shape `random_id` makes.
        assert!(find(&PER_ACCOUNT, dir.path(), "../escape").is_err());
        remove_stray_dev_key(&PER_ACCOUNT, dir.path());
        assert!(!dir.path().join(PER_ACCOUNT.dev_key_file).exists());
    }

    #[test]
    fn a_random_id_has_the_shape_it_is_checked_by() {
        let id = random_id().expect("an id");
        assert!(is_random_id(&id), "{id}");
        assert!(!is_random_id(""));
        assert!(!is_random_id(&id.to_uppercase()));
        assert!(!is_random_id("../../etc/passwd"));
        assert!(!is_random_id(&id[1..]));
    }
}
