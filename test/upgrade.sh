#!/bin/sh
# test/upgrade.sh NEW [PREVIOUS]: NEW serves S3 on fresh data, opens PREVIOUS's data with
# every object as it was (when both say the same io.arkitekt.storage.format), and refuses
# data of another format.
set -eu
new="$1"
previous="${2:-}"
key=lagertest
secret=lagertest-secret
run="lagertest-$$"
work="$(mktemp -d)"

cleanup() {
  docker rm -f "$run" >/dev/null 2>&1 || true
  for v in fresh upgraded foreign; do docker volume rm "$run-$v" >/dev/null 2>&1 || true; done
  rm -rf "$work"
}
trap cleanup EXIT

format_of() { docker image inspect -f '{{index .Config.Labels "io.arkitekt.storage.format"}}' "$1"; }

serve() { # IMAGE VOLUME
  docker rm -f "$run" >/dev/null 2>&1 || true
  docker run -d --name "$run" -e RUSTFS_ACCESS_KEY="$key" -e RUSTFS_SECRET_KEY="$secret" \
    -v "$2:/data" "$1" >/dev/null
  for _ in $(seq 90); do
    case "$(docker inspect -f '{{.State.Health.Status}}' "$run")" in
      healthy) return 0 ;;
    esac
    if [ "$(docker inspect -f '{{.State.Running}}' "$run")" != true ]; then break; fi
    sleep 1
  done
  docker logs "$run" >&2
  echo "FAIL: $1 did not become healthy" >&2
  exit 1
}

s3() {
  docker run --rm --network "container:$run" --user "$(id -u):$(id -g)" -e HOME=/tmp \
    -e AWS_ACCESS_KEY_ID="$key" -e AWS_SECRET_ACCESS_KEY="$secret" -e AWS_DEFAULT_REGION=us-east-1 \
    -v "$work:/work" amazon/aws-cli --endpoint-url http://127.0.0.1:9000 "$@" >/dev/null
}

fill() { # Twenty small objects and one past the multipart threshold.
  mkdir -p "$work/in/nested"
  for i in $(seq 20); do head -c "$((i * 997))" /dev/urandom > "$work/in/nested/$i.bin"; done
  head -c 12000000 /dev/urandom > "$work/in/large.bin"
  s3 s3 mb s3://probe
  s3 s3 sync /work/in s3://probe
}

same() { # Every object back, byte for byte.
  rm -rf "$work/out"
  s3 s3 sync s3://probe /work/out
  if ! diff -r "$work/in" "$work/out" >/dev/null; then
    echo "FAIL: $1" >&2
    exit 1
  fi
}

marked() {
  found="$(docker exec "$run" cat /data/.lager-format)"
  if [ "$found" != "$(format_of "$new")" ]; then
    echo "FAIL: the data is marked format '$found'" >&2
    exit 1
  fi
}

echo "fresh data on $new"
serve "$new" "$run-fresh"
fill
same "objects written to $new do not read back"
marked

if [ -n "$previous" ] && { docker image inspect "$previous" >/dev/null 2>&1 \
  || docker pull -q "$previous" >/dev/null 2>&1; }; then
  if [ "$(format_of "$previous")" = "$(format_of "$new")" ]; then
    echo "$previous's data on $new"
    rm -rf "$work/in"
    serve "$previous" "$run-upgraded"
    fill
    serve "$new" "$run-upgraded"
    same "$new does not read what $previous wrote"
    marked
  else
    echo "$previous writes format $(format_of "$previous"), $new $(format_of "$new"): a major, not opened in place"
  fi
else
  echo "no previous release to open"
fi

echo "data of another format is refused"
docker run --rm -v "$run-foreign:/data" --entrypoint sh "$new" -c 'echo 999 > /data/.lager-format'
docker rm -f "$run" >/dev/null
docker run -d --name "$run" -e RUSTFS_ACCESS_KEY="$key" -e RUSTFS_SECRET_KEY="$secret" \
  -v "$run-foreign:/data" "$new" >/dev/null
for _ in $(seq 20); do
  [ "$(docker inspect -f '{{.State.Running}}' "$run")" = true ] || break
  sleep 1
done
if [ "$(docker inspect -f '{{.State.Running}} {{.State.ExitCode}}' "$run")" != "false 1" ]; then
  echo "FAIL: $new did not refuse format 999" >&2
  exit 1
fi
echo "ok"
