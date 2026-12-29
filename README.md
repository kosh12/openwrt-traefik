# Traefik for OpenWRT

Traefik proxy for the OpenWRT operating system with embedded plugins
(modsecurity, crowdsec bouncer, geoblock, realip, rewrite-headers, robots-txt).

## Prebuilt packages

Starting from the first release, ready-to-install packages are built
automatically for OpenWrt **25.12.x** (APK format, the package manager of
OpenWrt 25.x) and attached to every GitHub release.
Supported targets (the most popular Wi-Fi 6/7 router platforms):

| Target               | Architecture       | Example devices                                  |
|----------------------|--------------------|--------------------------------------------------|
| mediatek/filogic     | aarch64_cortex-a53 | Redmi AX6000 / AX3000T / WR30U, Asus TUF-AX6000 |
| qualcommax/ipq807x   | aarch64_cortex-a76 | Xiaomi AX3600 / AX9000, Netgear RAX120          |
| armsr/armv8          | aarch64_generic    | generic ARMv8 (soft-routers, SBC, VMs)          |
| x86/64               | x86_64             | x86 soft-routers                                |

Download the package matching your router's architecture (check with
`cat /etc/openwrt_release` and `uname -m` on the router) and install it.

OpenWrt 25.x uses APK:

```sh
apk add ./traefik-3.8.3-r1_<arch>.apk
```

On older OpenWrt releases (opkg-based), use the `.ipk` variant:

```sh
opkg install traefik_3.8.3-r1_<arch>.ipk
```

If the package manager complains about dependencies, install them first
(`ca-bundle` and friends usually come with the system image).

## Building yourself

Drop this repository's contents into your OpenWrt build tree as a package
(e.g. `feeds/packages/net/traefik` or a local feed), then:

```sh
make package/traefik/compile
```

Note: traefik 3.8 requires Go 1.27, so the package depends on
`golang1.27/host` from the OpenWrt packages feed (OpenWrt 25.12+).