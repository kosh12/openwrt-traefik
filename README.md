# Traefik for OpenWRT

Traefik proxy for the OpenWRT operating system with embedded plugins
(modsecurity, crowdsec bouncer, geoblock, realip, rewrite-headers, robots-txt).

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
#    (replace v3.8.3 with the latest release tag)
ARCH=$(. /etc/openwrt_release && echo "$DISTRIBUTION_ARCHITECTURE")
wget -O /tmp/traefik.apk \
  "https://github.com/kosh12/openwrt-traefik/releases/download/v3.8.3/traefik-3.8.3-r1_${ARCH}.apk"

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