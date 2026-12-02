# AETH-NOMP

Aetheris-ready image derived from `theretromike/rmt-nomp`. It keeps NOMP's `/opt/config`
bind-mount layout, initializes missing configuration files without overwriting existing
files, and includes the Aetheris block-hash compatibility patch.

## What the image includes

- Base image pinned to
  `theretromike/rmt-nomp@sha256:8c9400002a068999975f2fb211905d98bb6faa7f2f58d0a2e54e5001eb746a86`.
- Portal defaults sourced from upstream commit
  [`e4767a61b5038f8256316e6cb642029d70be7f23`](https://github.com/TheRetroMike/rmt-nomp/tree/e4767a61b5038f8256316e6cb642029d70be7f23),
  with the unfinished website and admin center disabled by default.
- Aetheris coin/pool examples, initially disabled and containing no usable wallet or daemon credentials.
- The version-aware block ID patch for Aetheris; Scrypt remains the proof-of-work algorithm.

This is a compatibility image, **not** a Node.js modernization: the pinned upstream image uses
the legacy Node 10 runtime. The GHCR workflow builds and publishes this repository on pushes
to `main` and `v*` tags. No image is published from this working session. After the workflow
publishes the package, it may need to be changed to **Public** once under the package's
GitHub settings before anonymous `docker pull` works. Use a published version tag for
repeatable installs; `latest` follows `main`.

## First install

After a workflow run has published the package:

```bash
mkdir -p /home/pool/.aeth-nomp/config/coins
mkdir -p /home/pool/.aeth-nomp/config/pool_configs

docker pull ghcr.io/aetherischain/aeth-nomp:latest
docker run --rm \
  -v /home/pool/.aeth-nomp/config:/opt/config \
  ghcr.io/aetherischain/aeth-nomp:latest init
```

The `init` command creates `config.json`, `coins/aetheris.json`, and the disabled
`pool_configs/aetheris.json` only if each file is absent. Edit the new pool file with your
own wallet, daemon host/RPC credentials, and chosen stratum port before enabling it. Never
expose daemon RPC publicly. Example files have no real credentials or wallet addresses.
For example:

```bash
nano /home/pool/.aeth-nomp/config/config.json
nano /home/pool/.aeth-nomp/config/pool_configs/aetheris.json
```

On Linux, if the daemon runs on the same host and listens on loopback, start the pool with
host networking:

```bash
docker run -d --name aeth-nomp --network host --restart always \
  --log-opt max-size=10m --log-opt max-file=3 \
  -v /home/pool/.aeth-nomp/config:/opt/config \
  ghcr.io/aetherischain/aeth-nomp:latest
docker logs --tail 100 -f aeth-nomp
```

Host networking is Linux-specific. For Docker Desktop or a separate daemon container, use a
private network and set the daemon host in the pool config to an address reachable from the
NOMP container. Do not publish/map the daemon RPC port to the public internet.

Before starting the container, configure daemon JSON-RPC with a unique user/password and
restrict access to the pool host or private container network. Update the new pool file with
the wallet address controlled by this daemon, the reachable daemon host and RPC port, and
the matching RPC credentials. Choose a stratum port and difficulty for your miners. Keep
payment processing disabled until block submission and payouts have been tested. Do not
commit the edited files.

## Upgrade an existing `rmt-nomp` install

The image consumes the same config directory layout. You can keep using
`/home/pool/.rmt-nomp/config`; there is no need to move the files to `.aeth-nomp`.

First make a private backup of the existing config and pull the new image. The backup contains
credentials and wallet configuration; keep it private:

```bash
umask 077
CONFIG=/home/pool/.rmt-nomp/config
BACKUP="$HOME/aeth-nomp-config-$(date +%Y%m%d-%H%M%S).tar.gz"
tar -C "$(dirname "$CONFIG")" -czf "$BACKUP" "$(basename "$CONFIG")"
docker pull ghcr.io/aetherischain/aeth-nomp:latest
docker run --rm -v "$CONFIG:/opt/config" \
  ghcr.io/aetherischain/aeth-nomp:latest init
```

Initialization preserves every existing file. If `coins/aetheris.json` already exists, merge
these fields into that file (keep any other network-specific values you already use):

```json
"reward": "POS",
"txMessages": false,
"blockHashSha256dVersion": 7
```

Keep your existing pool config, wallet address, credentials, stratum ports, and portal
settings. Stop the old container but do not remove it; the new container uses the same
mounted config directory:

```bash
docker stop rmt-nomp
docker run -d --name aeth-nomp --network host --restart always \
  --log-opt max-size=10m --log-opt max-file=3 \
  -v "$CONFIG:/opt/config" \
  ghcr.io/aetherischain/aeth-nomp:latest
docker logs --tail 100 -f aeth-nomp
```

Confirm the pool starts and reports `Detected Reward Type: POS`. For a future image upgrade,
stop the current `aeth-nomp` and rename it to a dated rollback name before starting the new
one, so its container remains available. Do not reuse a version tag for different contents.
For example, before replacing an existing AETH-NOMP container:

```bash
docker stop aeth-nomp
docker rename aeth-nomp aeth-nomp-rollback-20261202
# Start the newly pulled image under the name aeth-nomp as shown above.
```

## Rollback

If the new container fails, stop it. To restore the saved config without leaving newer files
behind, move the current config directory aside under a dated name, then extract the backup
into its now-empty parent directory. This retains both trees and does not delete data:

```bash
docker stop aeth-nomp
FAILED_CONFIG="${CONFIG}.failed-$(date +%Y%m%d-%H%M%S)"
mv "$CONFIG" "$FAILED_CONFIG"
mkdir -p "$(dirname "$CONFIG")"
tar -xzf "$BACKUP" -C "$(dirname "$CONFIG")"
```

For the first migration from the original `rmt-nomp` container, restart that retained
container after the backup is restored:

```bash
docker start rmt-nomp
```

For an image-to-image upgrade, rename the failed container out of the way, rename the
retained old container back, restore its config tree as above if required, and start it:

```bash
docker rename aeth-nomp aeth-nomp-failed-20261202
docker rename aeth-nomp-rollback-20261202 aeth-nomp
docker start aeth-nomp
```

Keep the old container and backup until the new pool has been observed working; this guide
does not delete containers or data.

`submitblock` returning without an RPC error is not proof of active-chain acceptance. For a
candidate block, inspect the daemon's submission result/reason and verify the hash with
`getblock`; use `getblockhash <height>` to confirm active-chain inclusion.

## Aetheris defaults

The profile defaults to Scrypt PoW and includes mainnet/testnet peer-magic values. Daemon
ports below are source defaults and can be overridden in daemon configuration:

| Network | RPC port | P2P port | Peer magic |
| --- | ---: | ---: | --- |
| Mainnet | `25197` | `25198` | `63ea25b9` |
| Testnet | `35197` | `35198` | `b27204e6` |
| Regtest | `35715` | `35714` | `63ea2506` |

Aetheris serializes a timestamp for version-1 transactions and always serializes the block
signature vector. NOMP's legacy `coin.reward: "POS"` value is a chain-compatibility flag,
despite its name: it tells NOMP to serialize those required fields and encode the PoW
coinbase output using the configured pool address's key. It does not select PoS mining,
create stakes, or pay staking rewards. `"algorithm": "scrypt"` still selects PoW share
hashing; staking is controlled by the daemon/wallet. The pool reward address and miner
payout behavior are configured separately in the pool and payment-processing settings.
Aetheris uses Scrypt for proof-of-work but switches the block ID to SHA256d for header
versions above 6. The included stratum patch adjusts only that block ID/daemon lookup for
versions 7 and above.

### Troubleshooting: startup reports `Detected Reward Type: POW`

For Aetheris the loaded coin profile should specify `"algorithm": "scrypt"`,
`"reward": "POS"`, `"txMessages": false`, and `"blockHashSha256dVersion": 7`. The
`"reward": "POS"` value is only NOMP's legacy serialization/coinbase-encoding flag; it does
not change mining from PoW to PoS or send PoS staking rewards to a wallet. The Scrypt
algorithm still validates PoW shares; staking is wallet/daemon behavior. Miner payouts are
controlled separately by the pool/payment configuration. The startup line should then say
`Detected Reward Type: POS`.

Do not set `reward` to `"POW"` as a way to choose PoW mining. That omits Aetheris's required
version-1 coinbase timestamp and block-signature vector, and the unpatched legacy stratum code
also stops using its Scrypt block-hash path for this profile.

When `reward` is unset, this NOMP fork auto-detects POS only if its configured daemon's
`getdifficulty` response is an object containing `proof-of-stake`; otherwise it selects POW.
If the daemon's `getdifficulty` output is that PoW/PoS object but startup still reports POW,
check that the active pool config points to `aetheris.json`, inspect the mounted
`/opt/config/coins/aetheris.json` for an explicit `"reward": "POW"` or missing fields, and
confirm NOMP is querying the same daemon/network. The image's init command copies defaults
only when files are absent, so it does not update an existing mounted coin profile; merge
these fields into that file manually, then restart NOMP. If it still reports POW, compare the
live daemon's `getdifficulty` response with the pool's actual daemon endpoint and retain the
startup lines for diagnosis.

The SHA256d compatibility patch is a separate requirement for version-7-and-later block ID
lookups; a POS startup line does not confirm the patch is installed or prove a block was
accepted. Check the daemon's submission result and query the correct block ID as described
above.

This is a source-based compatibility fix, not a confirmed live resolution. Verify block
submission and active-chain status with the daemon; if a candidate is still rejected, retain
the template version and raw `submitblock` response/error for diagnosis.

## References

- [Aetheris daemon source](https://github.com/aetherischain/aetheris-source)
- [rmt-nomp source](https://github.com/TheRetroMike/rmt-nomp)
- [Published image package](https://github.com/aetherischain/AETH-NOMP/pkgs/container/aeth-nomp)
