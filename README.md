# lager-server

The object storage of an [Arkitekt](https://arkitekt.live) deployment, published as
`jhnnsrs/lager`. It is the official [RustFS](https://rustfs.com) image, pinned by tag and
digest, with a healthcheck and labels a deployment can read. Nothing else changes:
configure it as RustFS (`RUSTFS_ACCESS_KEY`, `RUSTFS_SECRET_KEY`, `RUSTFS_VOLUMES`,
`RUSTFS_ADDRESS`), and mount the data at `/data`.

The RustFS release it carries is the one its `FROM` line names, and its
`io.arkitekt.rustfs.version` label.

| Label | What it says |
| --- | --- |
| `io.arkitekt.rustfs.version` | The RustFS release inside. |
| `io.arkitekt.storage.format` | The data format: moves only when a release cannot open the previous one's `/data`. |

## The data's format

On start the image writes its format into `/data/.lager-format`, and refuses to start on
data of another one. Data without a marker is new, or format 1's.

## Versions

Releases are tags: a push to `main` cuts a stable version, a push to `next` a release
candidate. Each one publishes `jhnnsrs/lager` for `linux/amd64` and `linux/arm64` under its
version (`X.Y.Z`, `X.Y`, `X`), plus `latest` from `main`.

The version is this image's own, not RustFS's. A new RustFS that reads the same data is a
minor; the major moves with `io.arkitekt.storage.format`, when the data has to be moved
rather than opened. Deployments follow a major (`jhnnsrs/lager:1`).

Dependabot proposes each RustFS release as a PR. `test/upgrade.sh` runs on it and before
every release: the image must serve fresh data, open the last release's data with every
object as it was, and refuse data of another format. A bump that fails it is a new
format, and a major.
