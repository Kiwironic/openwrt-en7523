# SPDX-License-Identifier: GPL-2.0-only
# Append to target/linux/airoha/modules.mk. No AUTOLOAD: load the drivers by hand first.

define KernelPackage/phy-airoha-xpon
  SUBMENU:=$(OTHER_MENU)
  TITLE:=Airoha EN7523 xPON PHY
  KCONFIG:=CONFIG_PHY_AIROHA_XPON
  FILES:=$(LINUX_DIR)/drivers/phy/airoha/phy-airoha-xpon.ko
endef

$(eval $(call KernelPackage,phy-airoha-xpon))

define KernelPackage/optical-frontend
  SUBMENU:=$(OTHER_MENU)
  TITLE:=Optical front end core
  DEPENDS:=+kmod-hwmon-core
  KCONFIG:=CONFIG_OPTICAL_FRONTEND
  FILES:=$(LINUX_DIR)/drivers/net/optical/optical_frontend.ko
endef

$(eval $(call KernelPackage,optical-frontend))

define KernelPackage/airoha-lddla
  SUBMENU:=$(OTHER_MENU)
  TITLE:=Airoha EN7571 optical front end
  DEPENDS:=+kmod-optical-frontend +kmod-i2c-core
  KCONFIG:=CONFIG_AIROHA_LDDLA_PHY
  FILES:=$(LINUX_DIR)/drivers/net/optical/airoha/airoha_lddla.ko
endef

$(eval $(call KernelPackage,airoha-lddla))

define KernelPackage/xpon
  SUBMENU:=$(OTHER_MENU)
  TITLE:=xPON core
  KCONFIG:=CONFIG_XPON
  FILES:=$(LINUX_DIR)/net/xpon/xpon.ko
endef

$(eval $(call KernelPackage,xpon))

define KernelPackage/xpon-omci
  SUBMENU:=$(OTHER_MENU)
  TITLE:=xPON OMCI agent (G.988)
  DEPENDS:=+kmod-xpon
  KCONFIG:=CONFIG_XPON_OMCI
  FILES:=$(LINUX_DIR)/net/xpon/omci/omci.ko
endef

$(eval $(call KernelPackage,xpon-omci))

define KernelPackage/xpon-oam
  SUBMENU:=$(OTHER_MENU)
  TITLE:=xPON OAM (EPON)
  DEPENDS:=+kmod-xpon
  KCONFIG:=CONFIG_XPON_OAM
  FILES:=$(LINUX_DIR)/net/xpon/oam/xpon-oam.ko
endef

$(eval $(call KernelPackage,xpon-oam))

define KernelPackage/airoha-xpon
  SUBMENU:=$(OTHER_MENU)
  TITLE:=Airoha EN7523 GPON MAC
  DEPENDS:=+kmod-xpon +kmod-xpon-omci +kmod-xpon-oam +kmod-phy-airoha-xpon +kmod-optical-frontend
  KCONFIG:=CONFIG_AIROHA_XPON_V1
  FILES:=$(LINUX_DIR)/drivers/net/ethernet/airoha/airoha-xpon.ko
endef

$(eval $(call KernelPackage,airoha-xpon))
