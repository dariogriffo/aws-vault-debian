aws_vault_VERSION=$1
BUILD_VERSION=$2
ARCH=${3:-amd64}  # Default to amd64 if no architecture specified

if [ -z "$aws_vault_VERSION" ] || [ -z "$BUILD_VERSION" ]; then
    echo "Usage: $0 <aws_vault_version> <build_version> [architecture]"
    echo "Example: $0 7.19.7 1 arm64"
    echo "Example: $0 7.19.7 1 all    # Build for all architectures"
    echo "Supported architectures: amd64, arm64, ppc64el, all"
    exit 1
fi

# Upstream (ByteNess/aws-vault, the maintained fork of 99designs/aws-vault)
# tags carry a "v" prefix (e.g. v7.19.7). The Linux builds are bare binaries
# named aws-vault-linux-<arch>, listed in aws-vault_sha256_checksums.txt.
UPSTREAM_URL="https://github.com/ByteNess/aws-vault/releases/download/v${aws_vault_VERSION}"
CHECKSUMS="aws-vault_sha256_checksums.txt"

# Map a Debian architecture to upstream's asset spelling. The binaries are
# built with cgo on ubuntu-latest, link only libc.so.6 (GLIBC_2.34 at most,
# so every suite we target can run them) and are UPX-compressed by upstream.
# They are shipped exactly as published, verified against upstream's checksums.
get_aws_vault_release() {
    local arch=$1
    case "$arch" in
        "amd64")   echo "aws-vault-linux-amd64" ;;
        "arm64")   echo "aws-vault-linux-arm64" ;;
        "ppc64el") echo "aws-vault-linux-ppc64le" ;;
        *)         echo "" ;;
    esac
}

# The asset is the binary itself (no archive). It is downloaded into a
# directory named after the asset as "aws-vault" and checked against
# upstream's checksums file.
download_release() {
    local release=$1

    rm -rf "$release" || true
    mkdir -p "$release"

    if ! wget -q -O "$release/$release" "${UPSTREAM_URL}/${release}"; then
        echo "❌ Failed to download ${release}"
        return 1
    fi

    if ! wget -q -O "${release}.sha256" "${UPSTREAM_URL}/${CHECKSUMS}" \
        || ! grep "  ${release}\$" "${release}.sha256" | (cd "$release" && sha256sum -c --quiet -); then
        echo "❌ Checksum verification failed for ${release}"
        rm -f "${release}.sha256"
        return 1
    fi
    rm -f "${release}.sha256"

    mv "$release/$release" "$release/aws-vault"
    chmod +x "$release/aws-vault"
}

# Shell completions are plain files in upstream's source tree
# (contrib/completions), the same ones Homebrew installs. They are taken from
# the source archive at the same tag, once, and shared by every architecture.
SRC_ARCHIVE="aws-vault-src-${aws_vault_VERSION}.tar.gz"
SRC_DIR="aws-vault-${aws_vault_VERSION}"
fetch_completions() {
    rm -rf "$SRC_DIR" completions
    if ! wget -q "https://github.com/ByteNess/aws-vault/archive/refs/tags/v${aws_vault_VERSION}.tar.gz" -O "$SRC_ARCHIVE"; then
        echo "❌ Failed to download the aws-vault source archive"
        return 1
    fi
    if ! tar -xzf "$SRC_ARCHIVE" "$SRC_DIR/contrib/completions"; then
        echo "❌ Unexpected source layout: $SRC_DIR/contrib/completions not found"
        return 1
    fi
    rm -f "$SRC_ARCHIVE"

    local c="$SRC_DIR/contrib/completions"
    for f in bash/aws-vault.bash zsh/aws-vault.zsh fish/aws-vault.fish; do
        if [ ! -f "$c/$f" ]; then
            echo "❌ Unexpected source layout: $c/$f not found"
            return 1
        fi
    done

    # vendor completion directories: Debian's own zsh and fish search them,
    # and they never collide with files the shells ship themselves.
    install -D -m 644 "$c/bash/aws-vault.bash" completions/usr/share/bash-completion/completions/aws-vault
    install -D -m 644 "$c/zsh/aws-vault.zsh"   completions/usr/share/zsh/vendor-completions/_aws-vault
    install -D -m 644 "$c/fish/aws-vault.fish" completions/usr/share/fish/vendor_completions.d/aws-vault.fish
    rm -rf "$SRC_DIR"
}

# Function to build for a specific architecture
build_architecture() {
    local build_arch=$1
    local aws_vault_release

    aws_vault_release=$(get_aws_vault_release "$build_arch")
    if [ -z "$aws_vault_release" ]; then
        echo "❌ Unsupported architecture: $build_arch"
        echo "Supported architectures: amd64, arm64, ppc64el"
        return 1
    fi

    echo "Building for architecture: $build_arch using $aws_vault_release"

    if ! download_release "$aws_vault_release"; then
        echo "❌ Failed to prepare aws-vault binary for $build_arch"
        return 1
    fi

    # One package for every suite: upstream ships one binary per architecture,
    # so only the old ~<suite> version suffix ever differed. The fixed ~griffo
    # keeps it below the distro's own build of the same version.
    FULL_VERSION="$aws_vault_VERSION-${BUILD_VERSION}~griffo_${build_arch}"
    echo "  Building $FULL_VERSION"

    if ! docker build . -t "aws-vault-$build_arch" \
        --build-arg aws_vault_VERSION="$aws_vault_VERSION" \
        --build-arg BUILD_VERSION="$BUILD_VERSION" \
        --build-arg FULL_VERSION="$FULL_VERSION" \
        --build-arg ARCH="$build_arch" \
        --build-arg aws_vault_RELEASE="$aws_vault_release"; then
        echo "❌ Failed to build Docker image for $build_arch"
        return 1
    fi

    id="$(docker create "aws-vault-$build_arch")"
    if ! docker cp "$id:/aws-vault_$FULL_VERSION.deb" - > "./aws-vault_$FULL_VERSION.deb"; then
        echo "❌ Failed to extract .deb package for $build_arch"
        return 1
    fi
    docker rm "$id" >/dev/null || true

    if ! tar -xf "./aws-vault_$FULL_VERSION.deb"; then
        echo "❌ Failed to extract .deb contents for $build_arch"
        return 1
    fi

    # Clean up the downloaded binary
    rm -rf "$aws_vault_release" || true

    echo "✅ Successfully built for $build_arch"
    return 0
}

if ! fetch_completions; then
    exit 1
fi

# Main build logic
if [ "$ARCH" = "all" ]; then
    echo "🚀 Building aws-vault $aws_vault_VERSION-$BUILD_VERSION for all supported architectures..."
    echo ""

    # Every Linux architecture upstream publishes
    ARCHITECTURES=("amd64" "arm64" "ppc64el")

    for build_arch in "${ARCHITECTURES[@]}"; do
        echo "==========================================="
        echo "Building for architecture: $build_arch"
        echo "==========================================="

        if ! build_architecture "$build_arch"; then
            echo "❌ Failed to build for $build_arch"
            exit 1
        fi

        echo ""
    done

    echo "🎉 All architectures built successfully!"
    echo "Generated packages:"
    ls -la aws-vault_*.deb
else
    # Build for single architecture
    if ! build_architecture "$ARCH"; then
        exit 1
    fi
fi

rm -rf completions
