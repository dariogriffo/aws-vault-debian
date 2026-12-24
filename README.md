![GitHub Downloads (all assets, all releases)](https://img.shields.io/github/downloads/dariogriffo/aws-vault-debian/total)
![GitHub Downloads (all assets, latest release)](https://img.shields.io/github/downloads/dariogriffo/aws-vault-debian/latest/total)
![GitHub Release](https://img.shields.io/github/v/release/dariogriffo/aws-vault-debian)
![GitHub Release Date](https://img.shields.io/github/release-date/dariogriffo/aws-vault-debian)

<h1>
   <p align="center">
     <a href="https://github.com/ByteNess/aws-vault"><img src="https://github.com/dariogriffo/aws-vault-debian/blob/main/aws-vault-logo.svg" alt="aws-vault Logo" width="128" style="margin-right: 20px"></a>
     <a href="https://www.debian.org/"><img src="https://github.com/dariogriffo/aws-vault-debian/blob/main/debian-logo.png" alt="Debian Logo" width="104" style="margin-left: 20px"></a>
     <br>aws-vault for Debian
   </p>
</h1>
<p align="center">
 aws-vault stores AWS credentials in your keyring and hands short-lived session credentials to the commands that need them.
</p>

# aws-vault for Debian

This repository contains build scripts to produce the _unofficial_ Debian packages
(.deb) for [aws-vault](https://github.com/ByteNess/aws-vault), hosted at
[deb.griffo.io](https://deb.griffo.io)

The upstream is [ByteNess/aws-vault](https://github.com/ByteNess/aws-vault), the
actively maintained fork of the original
[99designs/aws-vault](https://github.com/99designs/aws-vault) (whose last release
is v7.2.0, from 2023). Homebrew's `aws-vault` formula builds the same fork.

Currently supported distros are:
- Debian Bookworm (v12), Trixie (v13), Forky (v14), Sid
- Ubuntu Jammy (22.04), Noble (24.04), Questing (25.10), Resolute (26.04), Stonking (26.10)

Supported architectures:
- amd64 (x86_64) - All distributions
- arm64 (aarch64) - All distributions
- ppc64el (POWER, little endian) - All distributions

Upstream publishes no i386, armel, armhf, riscv64 or loong64 Linux binaries, so
those architectures are not available.

The package installs `/usr/bin/aws-vault` with bash, zsh and fish completions
(upstream's `contrib/completions`). The binary is upstream's release asset byte
for byte, checked against upstream's SHA-256 checksums. It links only glibc
(2.34 or newer, which every supported suite has) and is UPX-compressed by
upstream. Its other dependency is `ca-certificates`, for TLS to AWS.

Neither Debian nor Ubuntu packages aws-vault.

## Keyring backends on Linux

aws-vault never writes your access keys to `~/.aws/credentials`; it keeps them
in a keyring backend. Pick one with `--backend=<name>` or
`AWS_VAULT_BACKEND=<name>`. The default on Linux is `secret-service`, which
needs a desktop keyring; on a server, in a container or over SSH, set
`AWS_VAULT_BACKEND=file` (or `keyctl`, or `pass`). This package pulls none of
them in; install the one you use (they are listed as `Suggests`):

| Backend | What it needs | Package |
|---|---|---|
| `secret-service` | A Secret Service provider on the D-Bus session bus: GNOME Keyring, KWallet 6 or KeePassXC | `gnome-keyring` (a desktop session usually has one) |
| `kwallet` | The KWallet daemon (`org.kde.kwalletd5` on D-Bus) | `kwallet6` (Trixie, Noble and newer) or `libkf5wallet-bin` |
| `pass` | [pass](https://www.passwordstore.org/) with an initialised store (`pass init <gpg-id>`) | `pass` |
| `keyctl` | The Linux kernel keyring; nothing to install. Keys don't survive a reboot | none |
| `file` | Nothing: encrypted files in `~/.awsvault/keys`, protected by a passphrase (`AWS_VAULT_FILE_PASSPHRASE` to script it). The usual choice on headless servers and in containers | none |
| `op`, `op-connect`, `op-desktop` | 1Password (service account token, Connect server, or the desktop app's SDK library `libop_sdk_ipc_client.so`) | not in Debian or Ubuntu |
| `proton-pass` | Proton Pass | not in Debian or Ubuntu |
| `oo7` | Nothing: a keyring file in oo7-daemon's format, unlocked through the XDG desktop portal or a passphrase | none |

`passage` is also listed, but the `passage` package in Debian and Ubuntu is an
unrelated game; aws-vault's backend wants the age-based
[passage](https://github.com/FiloSottile/passage) script on your `PATH`.

Other optional helpers (also `Suggests`):
- `xdg-utils`: `aws-vault login` opens the AWS console in your browser with `xdg-open`.
- `zenity` or `kdialog`: graphical MFA prompts (`--prompt=zenity`, `--prompt=kdialog`).
- `yubikey-manager`: `--prompt=ykman` reads MFA codes from a YubiKey.

`aws-vault exec --ec2-server` also needs `sudo` and `ip` (iproute2) to add the
169.254.169.254 address to the loopback interface.

This is an unofficial community project to provide a package that's easy to
install on Debian. If you're looking for the aws-vault source code, see
[ByteNess/aws-vault](https://github.com/ByteNess/aws-vault).

## Install/Update

📖 **Step-by-step install guide:** [Debian](https://deb.griffo.io/install-latest-aws-vault-in-debian.html) · [Ubuntu](https://deb.griffo.io/install-latest-aws-vault-in-ubuntu.html)

### The Debian way

> ⚠️ **apt access requires a yearly subscription**
> ([deb.griffo.io](https://deb.griffo.io)). To use this tool for free, download
> the .deb from the [Releases](https://github.com/dariogriffo/aws-vault-debian/releases) page
> and install it manually (see below).

```sh
sudo install -d -m 0755 /etc/apt/keyrings
curl -fsSL https://deb.griffo.io/EA0F721D231FDD3A0A17B9AC7808B4DD62C41256.asc | sudo gpg --dearmor --yes -o /etc/apt/keyrings/deb.griffo.io.gpg
echo "deb [signed-by=/etc/apt/keyrings/deb.griffo.io.gpg] https://deb.griffo.io/apt $(lsb_release -sc 2>/dev/null) main" | sudo tee /etc/apt/sources.list.d/deb.griffo.io.list
sudo apt update
sudo apt install -y aws-vault
```

### Manual Installation

1. Download the .deb package for your architecture from
   the [Releases](https://github.com/dariogriffo/aws-vault-debian/releases) page.
2. Install the downloaded .deb package.

```sh
sudo apt install ./<filename>.deb
```
## Updating

To update to a new version, just follow any of the installation methods above. There's no need to uninstall the old version; it will be updated correctly.

## Building

### Build for single architecture
```sh
./build.sh <aws_vault_version> <build_version> <architecture>
# Example: ./build.sh 7.19.7 1 arm64
```

### Build for all architectures
```sh
./build.sh <aws_vault_version> <build_version> all
# Example: ./build.sh 7.19.7 1 all
```

## Roadmap

- [x] Produce a .deb package on GitHub Releases
- [x] Set up a debian mirror for easier updates
- [x] Multi-architecture support (amd64, arm64, ppc64el)

## Disclaimer

- This repo is not open for issues related to aws-vault. This repo is only for _unofficial_ Debian packaging.
