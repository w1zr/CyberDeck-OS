# Releasing CyberDeck OS (for the maintainer)

A release has two parts on GitHub:
- **the ISO** (`vVERSION` releases, e.g. `v0.4`; one per version): what people download and install;
- **the package repository** (the `repo` release): what installed systems update from. It holds
  `cyberdeck-desktop`, `calamares` and the boot menu themes, the package list `cyberdeck.db`, and
  a signature (`.sig`) for each, made with CyberDeck's signing key.

## Once: the signing key
The key proves updates come from you. Its **private half never leaves your PC** and is never
committed; only its public half goes in the repository (`arch/keys/cyberdeck-packages.asc`) and
into every CyberDeck install.

In Git Bash on the build PC:

```sh
gpg --quick-generate-key "CyberDeck OS packages <97045531+w1zr@users.noreply.github.com>" ed25519 sign never
```

It asks for a **passphrase**: pick a strong one and keep it in your password manager. Then save
the public half in the repository:

```sh
cd "/c/CyberDeck OS"
gpg --armor --export "CyberDeck OS packages" > arch/keys/cyberdeck-packages.asc
gpg --show-keys arch/keys/cyberdeck-packages.asc       # note the fingerprint
```

**Back up the private key** somewhere safe and offline (a USB stick in a drawer, your password
manager): if you lose it, installed systems can't get CyberDeck updates from a new key without a
manual step.

```sh
gpg --armor --export-secret-keys "CyberDeck OS packages" > /e/cyberdeck-signing-key-BACKUP.asc   # e.g. a USB stick
```

Never put that file in the repository or upload it anywhere.

## Every release
1. Commit your changes. Update `docs/RELEASE-NOTES.md` (what's new, known issues).
   Raise `VERSION` in `arch/cyberdeck.conf` for a new ISO version.
2. Build (WSL, about 20 minutes):
   `wsl -u root -e bash "/mnt/c/CyberDeck OS/arch/build.sh"`.
   This makes `out/cyberdeck-os-VERSION-x86_64.iso` (+ `.sha256`) and `out/repo/` (the packages).
   If your `arch/local.conf` says `LIVE_MODE=desktop`, or a VM is using `out/`'s ISO, build the
   release into its own folder instead and publish from there:
   `wsl -u root -e env LIVE_MODE=installer "OUTDIR=/mnt/c/CyberDeck OS/out/release" bash "/mnt/c/CyberDeck OS/arch/build.sh"`,
   then `OUT=out/release arch/release.sh repo` and `OUT=out/release arch/release.sh iso`.
3. Test the ISO in the VM (boot, desktop, Settings, the installer up to its summary page).
4. Publish, in Git Bash:

   ```sh
   arch/release.sh check     # what would be published
   arch/release.sh repo      # signs the packages (asks for the passphrase) and uploads them
   arch/release.sh iso       # uploads the ISO as a new release
   git push
   ```

Installed systems pick up the `repo` upload with their next update. You can publish `repo`
alone (a desktop fix) without a new ISO.

## Rules
- Packages come from Arch's official repositories or are built from official upstream source
  with pinned checksums (`arch/pkg/*/PKGBUILD`). No unverified binaries.
- One file on GitHub may be 2 GB at most; `release.sh iso` refuses a bigger ISO.
- Never publish the private key, `out/vm-test-login.txt` or anything from `out/` other than the
  ISO, its `.sha256` and `out/repo/`.
