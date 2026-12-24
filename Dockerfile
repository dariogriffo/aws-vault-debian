FROM debian:bookworm

ARG aws_vault_VERSION
ARG BUILD_VERSION
ARG FULL_VERSION
ARG ARCH
ARG aws_vault_RELEASE

RUN mkdir -p /output/usr/bin
RUN mkdir -p /output/usr/share/doc/aws-vault
RUN mkdir -p /output/DEBIAN

# Upstream's binary, byte for byte (UPX-compressed by upstream, verified
# against its checksums in build_debian.sh).
COPY ${aws_vault_RELEASE}/aws-vault /output/usr/bin/aws-vault

# Completions from upstream's contrib/completions, staged by build_debian.sh.
COPY completions/usr/share /output/usr/share

COPY output/DEBIAN/control /output/DEBIAN/
COPY output/DEBIAN/postinst /output/DEBIAN/postinst
COPY output/copyright /output/usr/share/doc/aws-vault/
COPY output/changelog.Debian /output/usr/share/doc/aws-vault/
COPY output/README.md /output/usr/share/doc/aws-vault/

# COPY keeps the host's file modes; normalise them (a 002 umask would leave
# group-writable files), then restore the executables.
RUN chmod -R u=rwX,go=rX /output \
 && chmod 755 /output/usr/bin/aws-vault /output/DEBIAN/postinst

RUN sed -i "s/FULL_VERSION/$FULL_VERSION/" /output/usr/share/doc/aws-vault/changelog.Debian
RUN sed -i "s/aws_vault_VERSION/$aws_vault_VERSION/" /output/DEBIAN/control
RUN sed -i "s/BUILD_VERSION/$BUILD_VERSION/" /output/DEBIAN/control
RUN sed -i "s/SUPPORTED_ARCHITECTURES/$ARCH/" /output/DEBIAN/control

RUN dpkg-deb -Zxz --build /output /aws-vault_${FULL_VERSION}.deb
