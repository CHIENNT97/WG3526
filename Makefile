include $(TOPDIR)/rules.mk

PKG_NAME:=wg3526-wwan-web
PKG_VERSION:=1.0.0
PKG_RELEASE:=1
PKGARCH:=all
PKG_MAINTAINER:=CHIENNT97 <nguyentrungchien24241997@gmail.com>

include $(INCLUDE_DIR)/package.mk

define Package/wg3526-wwan-web
	SECTION:=net
	CATEGORY:=Network
	SUBMENU:=WWAN
	TITLE:=WG3526 BY NTC - WWAN Dashboard (DW5829e / L860-GL / EC20F)
	URL:=https://github.com/CHIENNT97/WG3526
	DEPENDS:=+uhttpd +lua +luci-lib-jsonc +luci-lib-nixio +luci-base +comgt +atinout +modemmanager +firewall4
endef

define Package/wg3526-wwan-web/description
	Standalone responsive WWAN signal, SMS, Wi-Fi, TTL, connected devices
	and Ping Watchdog web dashboard for WG3526 / OpenWrt / XWRT supporting
	Dell DW5829e (T77W968), Fibocom L860-GL and Quectel EC20F.
endef

define Package/wg3526-wwan-web/conffiles
/etc/wwan-watchdog.conf
endef

define Build/Compile
	:
endef

define Package/wg3526-wwan-web/install
	$(INSTALL_DIR) $(1)/usr/lib/lua
	$(INSTALL_DATA) ./www/lib/wwan_auth.lua $(1)/usr/lib/lua/wwan_auth.lua

	$(INSTALL_DIR) $(1)/www/cgi-bin
	$(INSTALL_BIN) ./www/cgi-bin/wwan-auth $(1)/www/cgi-bin/wwan-auth
	$(INSTALL_BIN) ./www/cgi-bin/wwan-status $(1)/www/cgi-bin/wwan-status
	$(INSTALL_BIN) ./www/cgi-bin/wwan-ec20-action $(1)/www/cgi-bin/wwan-ec20-action
	$(INSTALL_BIN) ./www/cgi-bin/wwan-l860-action $(1)/www/cgi-bin/wwan-l860-action
	$(INSTALL_BIN) ./www/cgi-bin/wwan-dw5829-action $(1)/www/cgi-bin/wwan-dw5829-action
	$(INSTALL_BIN) ./www/cgi-bin/wwan-sms $(1)/www/cgi-bin/wwan-sms
	$(INSTALL_BIN) ./www/cgi-bin/wwan-wifi $(1)/www/cgi-bin/wwan-wifi
	$(INSTALL_BIN) ./www/cgi-bin/wwan-ttl $(1)/www/cgi-bin/wwan-ttl
	$(INSTALL_BIN) ./www/cgi-bin/wwan-clients $(1)/www/cgi-bin/wwan-clients
	$(INSTALL_BIN) ./www/cgi-bin/wwan-watchdog $(1)/www/cgi-bin/wwan-watchdog

	$(INSTALL_DIR) $(1)/usr/sbin
	$(INSTALL_BIN) ./www/sbin/wwan-watchdog $(1)/usr/sbin/wwan-watchdog

	$(INSTALL_DIR) $(1)/etc/init.d
	$(INSTALL_BIN) ./www/init.d/wwan-watchdog $(1)/etc/init.d/wwan-watchdog

	$(INSTALL_DIR) $(1)/www/wwan
	$(INSTALL_DATA) ./www/wwan/index.html $(1)/www/wwan/index.html

	$(INSTALL_DIR) $(1)/etc
	$(INSTALL_CONF) ./files/etc/wwan-watchdog.conf $(1)/etc/wwan-watchdog.conf

	$(INSTALL_DIR) $(1)/etc/uci-defaults
	$(INSTALL_BIN) ./files/etc/uci-defaults/99-wg3526-wwan-web $(1)/etc/uci-defaults/99-wg3526-wwan-web
endef

define Package/wg3526-wwan-web/postinst
#!/bin/sh
if [ -z "$${IPKG_INSTROOT}" ]; then
	if [ -x /etc/uci-defaults/99-wg3526-wwan-web ]; then
		/etc/uci-defaults/99-wg3526-wwan-web && rm -f /etc/uci-defaults/99-wg3526-wwan-web
	fi
fi
exit 0
endef

define Package/wg3526-wwan-web/prerm
#!/bin/sh
if [ -z "$${IPKG_INSTROOT}" ]; then
	if [ -x /etc/init.d/wwan-watchdog ]; then
		/etc/init.d/wwan-watchdog stop >/dev/null 2>&1 || true
		/etc/init.d/wwan-watchdog disable >/dev/null 2>&1 || true
	fi
	if [ -f /www/index.html.luci.bak ]; then
		cp -f /www/index.html.luci.bak /www/index.html
		chmod 644 /www/index.html
	fi
fi
exit 0
endef

$(eval $(call BuildPackage,wg3526-wwan-web))
