# Build the optional genesis_mineinfo helper using the main tree's autotools output.
#
# Prerequisites: run ./autogen.sh && ./configure ... && make (at least through libbitcoin_common)
# from the repository root (in-tree build: TOP_BUILDDIR == TOP_SRCDIR).
#
#   make -C contrib/genesis
#
# VPATH build:
#   make -C /path/to/zorkcoin/contrib/genesis TOP_SRCDIR=/path/to/zorkcoin TOP_BUILDDIR=/path/to/build

TOP_SRCDIR ?= $(abspath $(dir $(lastword $(MAKEFILE_LIST)))/../..)
TOP_BUILDDIR ?= $(TOP_SRCDIR)
SRC_MAKE = $(TOP_BUILDDIR)/src

.PHONY: all clean

all: genesis_mineinfo$(EXEEXT)

genesis_mineinfo$(EXEEXT):
	$(MAKE) -C $(SRC_MAKE) genesis_mineinfo$(EXEEXT)
	cp -f $(SRC_MAKE)/genesis_mineinfo$(EXEEXT) $(dir $(lastword $(MAKEFILE_LIST)))genesis_mineinfo$(EXEEXT)

clean:
	rm -f $(dir $(lastword $(MAKEFILE_LIST)))genesis_mineinfo$(EXEEXT)
	rm -f $(SRC_MAKE)/genesis_mineinfo$(EXEEXT)
