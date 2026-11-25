# SPDX-License-Identifier: GPL-2.0
# Copyright Amazon.com Inc. or its affiliates.
# AWS Graviton cpuidle driver.

obj-m += cpuidle-graviton.o

ifneq ($(KUNIT),)
obj-m += cpuidle-graviton-kunit.o
endif

KVER ?= $(shell uname -r)
KDIR ?= /lib/modules/$(KVER)/build
SRC  := $(shell pwd)
CONFDIR ?= /etc/modules-load.d

.PHONY: all modules modules_install config_install kunit kunit_run clean help

all: modules

modules:
	$(MAKE) -C $(KDIR) M=$(SRC) modules

modules_install:
	$(MAKE) -C $(KDIR) M=$(SRC) modules_install

config_install:
	install -D -o root -g root -m 0644 \
		cpuidle-graviton.conf $(CONFDIR)/cpuidle-graviton.conf

kunit:
	$(MAKE) -C $(KDIR) M=$(SRC) KUNIT=1 modules

kunit_run:
	./run-kunit.sh cpuidle-graviton-kunit.ko poll_until

clean:
	$(MAKE) -C $(KDIR) M=$(SRC) KUNIT=1 clean

help:
	@echo 'Targets:'
	@echo '  make                       build cpuidle-graviton.ko against $(KVER)'
	@echo '  sudo make modules_install  install into /lib/modules/$(KVER) and run depmod'
	@echo '  sudo make config_install   install $(CONFDIR)/cpuidle-graviton.conf to load at boot'
	@echo '  make kunit                 build the poll_until() KUnit test module'
	@echo '  sudo make kunit_run        load it and report the test results'
	@echo '  make clean                 remove build artifacts'
	@echo
	@echo 'Variables:'
	@echo '  KVER=<version>             target kernel version (default: uname -r)'
	@echo '  KDIR=<path>                kernel build tree (default: /lib/modules/$$(KVER)/build)'
	@echo '  CONFDIR=<path>             modules-load.d directory (default: /etc/modules-load.d)'
