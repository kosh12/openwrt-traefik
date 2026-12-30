# Directory of this Makefile (must be captured first, before any other
# include, so MAKEFILE_LIST still ends with this file). $(CURDIR) is NOT
# usable here: the OpenWrt build runs make from the buildroot root.
SELF_DIR:=$(dir $(abspath $(lastword $(MAKEFILE_LIST))))

include $(TOPDIR)/rules.mk

PKG_NAME:=traefik
PKG_VERSION:=3.8.3
PKG_RELEASE:=3

PKG_SOURCE:=$(PKG_NAME)-$(PKG_VERSION).tar.gz
PKG_SOURCE_URL:=https://codeload.github.com/traefik/traefik/tar.gz/v$(PKG_VERSION)?
PKG_HASH:=034919d9b81f4127802a3761f582997390dd16d56cec4ed68e180672ca342110

PKG_MAINTAINER:=Julian Rossbach <contact@juffma.de>
PKG_LICENSE:=MIT
PKG_LICENSE_FILES:=LICENSE.md

PKG_BUILD_DEPENDS:=golang1.27/host
PKG_BUILD_PARALLEL:=1
PKG_BUILD_FLAGS:=no-mips16

GO_PKG:=github.com/traefik/traefik
GO_PKG_LDFLAGS:=-s -w
# NOTE: the module path is github.com/traefik/traefik/v3 and the version
# package lives in pkg/version — pointing -X at the wrong symbol silently
# does nothing and the binary reports "dev".
GO_PKG_LDFLAGS_X:=github.com/traefik/traefik/v3/pkg/version.Version=$(PKG_VERSION)

include $(INCLUDE_DIR)/package.mk
include $(TOPDIR)/feeds/packages/lang/golang/golang-package.mk

define Build/Prepare
	$(call Build/Prepare/Default)
	# The traefik source tree ships without the compiled Web UI assets
	# (they are gitignored upstream and built by the traefik CI via
	# `make generate-webui`). Inject the prebuilt assets for this version
	# so the dashboard gets embedded into the binary; without them the
	# dashboard route fails at startup with
	# "parsing index template: pattern matches no files: index.html".
	$(TAR) -C $(PKG_BUILD_DIR)/webui/static -xzf $(SELF_DIR)webui-assets/traefik-webui-$(PKG_VERSION).tar.gz
endef

define Package/$(PKG_NAME)
	SUBMENU:=Web Servers/Proxies
	SECTION:=net
	CATEGORY:=Network
	TITLE:=Traefik, The Cloud Native Application Proxy
	URL:=https://github.com/traefik/traefik/
	DEPENDS:=$(GO_ARCH_DEPENDS) +ca-bundle
endef

define Package/$(PKG_NAME)/description
	Traefik, The Cloud Native Application Proxy
endef

define Package/$(PKG_NAME)/conffiles
/etc/config/$(PKG_NAME)
/etc/$(PKG_NAME)/$(PKG_NAME).yml
endef

define Package/$(PKG_NAME)/postinst
#!/bin/sh
# Create an unprivileged traefik user/group if they do not exist yet.
# UID/GID 502 is unused by the OpenWrt base system.
if ! grep -q '^traefik:' /etc/group 2>/dev/null; then
	echo 'traefik:x:502:' >> /etc/group
fi
if ! grep -q '^traefik:' /etc/passwd 2>/dev/null; then
	echo 'traefik:x:502:502:traefik proxy:/var/lib/traefik:/bin/false' >> /etc/passwd
fi
mkdir -p /var/lib/traefik
chown traefik:traefik /var/lib/traefik 2>/dev/null || true

# Let traefik own and modify its configuration directory.
if [ -d /etc/traefik ]; then
	chown -R traefik:traefik /etc/traefik 2>/dev/null || true
fi

# ACME certificate storage must only be readable/writable by traefik.
if [ -f /etc/traefik/acme.json ]; then
	chown traefik:traefik /etc/traefik/acme.json
	chmod 600 /etc/traefik/acme.json
fi
exit 0
endef

define Package/$(PKG_NAME)/install
	$(INSTALL_DIR) $(1)/usr/sbin
	$(INSTALL_BIN) $(GO_PKG_BUILD_BIN_DIR)/$(PKG_NAME) $(1)/usr/sbin

	$(INSTALL_DIR) $(1)/etc/config
	$(INSTALL_CONF) ./files/$(PKG_NAME).conf $(1)/etc/config/$(PKG_NAME)

	$(INSTALL_DIR) $(1)/etc/init.d
	$(INSTALL_BIN) ./files/$(PKG_NAME).init $(1)/etc/init.d/$(PKG_NAME)

	$(INSTALL_DIR) $(1)/etc/$(PKG_NAME)
	$(INSTALL_CONF) ./files/$(PKG_NAME).yml $(1)/etc/$(PKG_NAME)
endef

$(eval $(call GoBinPackage,$(PKG_NAME)))
$(eval $(call BuildPackage,$(PKG_NAME)))
