# Traefik for OpenWRT

Traefik proxy for the OpenWRT operating system with embedded plugins
(modsecurity, crowdsec bouncer, geoblock, realip, rewrite-headers, robots-txt).

## Security: non-privileged user by default

Traefik terminates TLS and parses untrusted network traffic, so a
vulnerability in it (or in a plugin) can be reached directly from the
internet. For security hardening this package runs
Traefik as a dedicated **unprivileged `traefik` user by default** — not as
root. If the proxy is compromised, the attacker gets a useless account
instead of full control over the router (firewall, keys, other services).

The `traefik` user and group (UID/GID 502) are created automatically by the
post-install script, which also gives `traefik` ownership of `/etc/traefik`
and fixes permissions on `acme.json` (see below).

The user and group are configurable via UCI:

```sh
uci set traefik.config.user='traefik'
uci set traefik.config.group='traefik'
uci commit traefik
/etc/init.d/traefik restart
```

You can use any existing user/group; if you pick a custom one, make sure it
exists and that it (or its group) can read `/etc/traefik/traefik.yml` and
write wherever Traefik needs to write (see below).

## Ports: forward 80/443 through the firewall

An unprivileged process **cannot bind ports below 1024** — so by default
Traefik cannot listen on 80/443 directly. Point Traefik at unprivileged
ports in `/etc/traefik/traefik.yml`:

```yaml
entryPoints:
  web:
    address: ":8080"
  websecure:
    address: ":8443"
```

…then forward ports 80/443 to them through the firewall. Add two redirects
to `/etc/config/firewall` (replace `192.168.1.1` with your router's LAN
address):

```
config redirect
        option name 'Traefik HTTP'
        option target 'DNAT'
        option src 'wan'
        option src_dport '80'
        option dest 'lan'
        option dest_ip '192.168.1.1'
        option dest_port '8080'
        option proto 'tcp'

config redirect
        option name 'Traefik HTTPS'
        option target 'DNAT'
        option src 'wan'
        option src_dport '443'
        option dest 'lan'
        option dest_ip '192.168.1.1'
        option dest_port '8443'
        option proto 'tcp'
```

Apply with `/etc/init.d/firewall restart`.

Alternatives (not recommended): run Traefik as root again
(`uci set traefik.config.user='root'`, same for group) — this defeats the
purpose of the hardening; or use `setcap`, which does not work on the
read-only squashfs root filesystem of OpenWrt.

## Let's Encrypt / ACME

If you use ACME, keep `acme.json` on **persistent** storage and make sure it
is private to the traefik user:

```yaml
# /etc/traefik/traefik.yml
certificatesResolvers:
  myresolver:
    acme:
      email: you@example.com
      storage: /etc/traefik/acme.json
```

- `/run/traefik` (the default `working_directory`) is RAM-backed: anything
  stored there (including certificates) is lost on reboot.
- The post-install script already sets `600` permissions and `traefik`
  ownership for `/etc/traefik/acme.json`. If you store it elsewhere, do it
  yourself: `chown traefik:traefik <file> && chmod 600 <file>`.

## Other non-root caveats

- The init script creates `working_directory` (`/run/traefik` by default)
  and hands it to the service user automatically — no action needed.
- Anything Traefik writes must live in a directory owned by the `traefik`
  user (e.g. logs, upload buffers). `/etc/traefik` is owned by `traefik`
  after installation.
- If you change `user`/`group` in UCI to an account that does not exist,
  the service will fail to start; check the system log (`logread`).

## Timezone in logs

Traefik is written in Go and does not read OpenWrt's `/etc/TZ`, so its log
timestamps would be in UTC. The init script passes the system timezone (or
`option timezone '...'` from UCI) to the process as `TZ`:

```sh
# Check what the system uses
cat /etc/TZ          # e.g. MSK-3
# Override for Traefik only if needed
uci set traefik.config.timezone='Europe/Moscow'   # requires the tzdata package
uci commit traefik
/etc/init.d/traefik restart
```

## Prebuilt packages

Ready-to-install packages are built automatically for OpenWrt **25.12.x**
(APK format — the package manager of OpenWrt 25.x) and attached to every
GitHub release. Supported targets (the most popular Wi-Fi 6/7 router platforms):

| Target               | Architecture       | Example devices                                  |
|----------------------|--------------------|--------------------------------------------------|
| mediatek/filogic     | aarch64_cortex-a53 | Redmi AX6000 / AX3000T / WR30U, Asus TUF-AX6000 |
| qualcommax/ipq807x   | aarch64_cortex-a76 | Xiaomi AX3600 / AX9000, Netgear RAX120          |
| armsr/armv8          | aarch64_generic    | generic ARMv8 (soft-routers, SBC, VMs)          |
| x86/64               | x86_64             | x86 soft-routers                                |

## Installing on the router

OpenWrt 25.x uses `apk`. Packages from this repository are **unsigned**,
so install them with `--allow-untrusted`. On the router's console
(SSH), run:

```sh
# 1. Check your architecture
#    (expected values: aarch64_cortex-a53, aarch64_cortex-a76,
#     aarch64_generic or x86_64)
. /etc/openwrt_release && echo "$DISTRIBUTION_ARCHITECTURE"

# 2. Download the package for your architecture
#    (replace v3.8.3-r4 with the latest release tag)
ARCH=$(. /etc/openwrt_release && echo "$DISTRIBUTION_ARCHITECTURE")
wget -O /tmp/traefik.apk \
  "https://github.com/kosh12/openwrt-traefik/releases/download/v3.8.3-r4/traefik-3.8.3-r4_${ARCH}.apk"

# 3. Install the unsigned package
apk add --allow-untrusted /tmp/traefik.apk

# 4. Start and enable the service
/etc/init.d/traefik enable
/etc/init.d/traefik start
```

Notes:

- `/tmp` is RAM-backed; if your router has little memory, download to
  persistent storage instead (e.g. `wget -O /root/traefik.apk ...`).
- The package depends on `ca-bundle`, which ships with the standard system
  image. If `apk` reports missing dependencies, install them first
  (`apk add ca-bundle`).
- Verify the download with the `SHA256SUMS.*` files attached to the release:
  `sha256sum /tmp/traefik.apk`.

## Building yourself

Drop this repository's contents into your OpenWrt build tree as a package
(e.g. `feeds/packages/net/traefik` or a local feed), then:

```sh
make package/traefik/compile
```

Note: traefik 3.8 requires Go 1.27, so the package depends on
`golang1.27/host` from the OpenWrt packages feed (OpenWrt 25.12+).
