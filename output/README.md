<div align="center">

# aws-vault

**Store AWS credentials in a keyring and use them safely.**

![GitHub Release](https://img.shields.io/github/v/release/ByteNess/aws-vault?display_name=tag)
![GitHub License](https://img.shields.io/github/license/ByteNess/aws-vault)

</div>

## About

aws-vault keeps your IAM access keys in a secure keyring instead of plain-text
`~/.aws/credentials`, and gives short-lived STS session credentials to the
commands that need them:

- `aws-vault add <profile>`: store a profile's access key
- `aws-vault exec <profile> -- aws s3 ls`: run a command with temporary credentials
- `aws-vault login <profile>`: open the AWS console (needs `xdg-open`)
- `aws-vault list`, `aws-vault rotate <profile>`, `aws-vault remove <profile>`

It handles MFA, role assumption and IAM Identity Center (SSO) from your
`~/.aws/config`.

This is [ByteNess/aws-vault](https://github.com/ByteNess/aws-vault), the
maintained fork of 99designs/aws-vault.

## Keyring backends on Linux

Choose one with `--backend` or `AWS_VAULT_BACKEND`. The default,
`secret-service`, needs a desktop keyring (GNOME Keyring, KWallet 6,
KeePassXC). Without one (servers, containers, SSH sessions) use `file`
(passphrase-encrypted files in `~/.awsvault/keys`), `keyctl` (kernel keyring)
or `pass`. Also available: `kwallet`, 1Password (`op`, `op-connect`,
`op-desktop`), `proton-pass`, `oo7`. None is installed by this package.

Bash, zsh and fish completions are included.

**[Read the documentation](https://github.com/ByteNess/aws-vault/blob/main/USAGE.md)**
