################################################################################
# DashTsumugi
################################################################################
DASHTSUMUGI_VERSION = 0.0.1
DASHTSUMUGI_SITE = $(BR2_EXTERNAL_DASHTSUMUGI_PATH)/../..
DASHTSUMUGI_SITE_METHOD = local
DASHTSUMUGI_LICENSE = GPL-3.0-only
DASHTSUMUGI_LICENSE_FILES = LICENSE
DASHTSUMUGI_CONF_OPTS = -DBUILD_TESTING=OFF
define DASHTSUMUGI_INSTALL_INIT_SYSV
	$(INSTALL) -D -m 0755 $(BR2_EXTERNAL_DASHTSUMUGI_PATH)/package/dashtsumugi/S99dashtsumugi $(TARGET_DIR)/etc/init.d/S99dashtsumugi
endef

$(eval $(cmake-package))
