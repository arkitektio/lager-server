#!/bin/sh
# Marks the data with the format this image writes, and refuses data of another format:
# the way RustFS data says which lager wrote it, as PG_VERSION does for Postgres.
set -e
marker="${LAGER_DATA}/.lager-format"
if [ -f "$marker" ]; then
  found="$(cat "$marker")"
  if [ "$found" != "$LAGER_STORAGE_FORMAT" ]; then
    echo "lager: ${LAGER_DATA} holds storage format ${found}; this image reads format ${LAGER_STORAGE_FORMAT}. Move the data, or run the image that wrote it." >&2
    exit 1
  fi
elif [ -d "$LAGER_DATA" ]; then
  # Unmarked data is new, or format 1's: RustFS 1.0.x, before the marker.
  if [ "$LAGER_STORAGE_FORMAT" != 1 ] && [ -n "$(ls -A "$LAGER_DATA")" ]; then
    echo "lager: ${LAGER_DATA} holds unmarked data, which format 1 wrote; this image reads format ${LAGER_STORAGE_FORMAT}." >&2
    exit 1
  fi
  echo "$LAGER_STORAGE_FORMAT" > "$marker" 2>/dev/null \
    || echo "lager: could not mark ${LAGER_DATA} with its format" >&2
fi
exec /etc/rustfs/entrypoint.sh "$@"
