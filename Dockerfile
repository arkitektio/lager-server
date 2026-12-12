# RustFS, the object storage of an Arkitekt hub, as Arkitekt pins it. Pinned by tag and
# digest: a new RustFS reaches a hub only through a release of this image.
FROM rustfs/rustfs:1.0.7@sha256:69bd3c4d8d79b74723bfd68c9fbd9085155d4d4b44a5a136d87502f3075cc68c

# Set by CI from the git tag. The major moves only when a release cannot run on the
# previous one's /data: what an update may not cross without moving the data.
ARG VERSION="0.0.0"

LABEL org.opencontainers.image.title="lager" \
      org.opencontainers.image.description="RustFS object storage for Arkitekt" \
      org.opencontainers.image.source="https://github.com/arkitektio/lager-server" \
      org.opencontainers.image.licenses="Apache-2.0" \
      org.opencontainers.image.version="${VERSION}" \
      io.arkitekt.rustfs.version="1.0.7" \
      io.arkitekt.storage.format="1"

# Upstream ships none. The port follows RUSTFS_ADDRESS (`:9000` by default).
HEALTHCHECK --interval=5s --timeout=3s --start-period=5s --retries=20 \
    CMD port="${RUSTFS_ADDRESS##*:}"; curl -fsS -o /dev/null "http://127.0.0.1:${port:-9000}/health" || exit 1
