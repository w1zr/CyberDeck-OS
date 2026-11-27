# Security

## Reporting a problem
If you find a security problem in CyberDeck OS (for example in its updates, the installer, the
lock screen or a tool that runs as root), please **don't open a public issue**. Use GitHub's
private report instead: the repository's **Security** tab > **Report a vulnerability**. Say what
you found and how to reproduce it; you'll get an answer as soon as possible.

Problems in Arch Linux's own packages belong to Arch: see https://security.archlinux.org.

## How CyberDeck protects you
- **Updates are signed.** CyberDeck's package repository and every package in it are signed with
  CyberDeck's key; pacman refuses anything that isn't (`SigLevel = Required DatabaseRequired`).
  Arch's packages are checked with Arch's keys as usual.
- **Nothing listens on the network** by default (the SSH server is off).
- **Admin actions ask first**: changing the boot menu, the login shell or system-wide settings
  goes through polkit and asks for your password.
- **The lock screen** checks your password with PAM, like the sign-in screen.
- **Packages** come from Arch's official repositories or are built from official upstream
  source with pinned checksums.
