# RustFS, the object storage of an Arkitekt hub, as Arkitekt pins it. Pinned by tag and
# digest: a new RustFS reaches a hub only through a release of this image. Dependabot
# proposes the bumps; test/upgrade.sh decides whether one opens the last release's data.
FROM rustfs/rustfs:1.0.7@sha256:69bd3c4d8d79b74723bfd68c9fbd9085155d4d4b44a5a136d87502f3075cc68c

# Set by CI: the git tag, and the RustFS release read off the FROM line above.
ARG VERSION="0.0.0"
ARG RUSTFS_VERSION="unknown"
# The data format. Moves, with the major, only when a release cannot open the last one's
# data.
ARG STORAGE_FORMAT="1"

LABEL org.opencontainers.image.title="lager" \
      org.opencontainers.image.description="RustFS object storage for Arkitekt" \
      org.opencontainers.image.source="https://github.com/arkitektio/lager-server" \
      org.opencontainers.image.licenses="Apache-2.0" \
      org.opencontainers.image.version="${VERSION}" \
      io.arkitekt.rustfs.version="${RUSTFS_VERSION}" \
      io.arkitekt.storage.format="${STORAGE_FORMAT}"

ENV LAGER_STORAGE_FORMAT="${STORAGE_FORMAT}" \
    LAGER_DATA="/data"

COPY --chmod=755 lager-entrypoint.sh /usr/local/bin/lager-entrypoint

# Upstream ships none. The port follows RUSTFS_ADDRESS (`:9000` by default).
HEALTHCHECK --interval=5s --timeout=3s --start-period=5s --retries=20 \
    CMD port="${RUSTFS_ADDRESS##*:}"; curl -fsS -o /dev/null "http://127.0.0.1:${port:-9000}/health" || exit 1

# A new ENTRYPOINT clears the inherited CMD, so it is said again.
ENTRYPOINT ["/usr/local/bin/lager-entrypoint"]
CMD ["rustfs"]
