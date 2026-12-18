# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake git-r3

DESCRIPTION="P2P messenger with end-to-end GOST encryption and onion routing"
HOMEPAGE="https://github.com/p33r0x/p33r0x"
EGIT_REPO_URI="https://github.com/p33r0x/p33r0x"

LICENSE="GPL-3+"
# Subslot 0 tracks the shared library SONAME (libp33r0x_core.so.0): an ABI
# break bumps the SOVERSION and the subslot, rebuilding the dependents.
SLOT="0/0"
IUSE="nls test"

BDEPEND="
	nls? ( sys-devel/gettext )
	test? ( dev-cpp/gtest )
"
DEPEND="
	dev-libs/openssl:=
	dev-libs/gost-engine
	dev-cpp/yaml-cpp:=
	dev-libs/spdlog:=
"
# The relayd unit runs as the unprivileged p33r0x user/group.
RDEPEND="${DEPEND}
	acct-user/p33r0x
	acct-group/p33r0x
"

RESTRICT="!test? ( test )"

src_configure() {
	local mycmakeargs=(
		# FHS: config files go to /etc, not /usr/etc. cmake.eclass does not
		# set SYSCONFDIR, and GNUInstallDirs would default it to
		# ${prefix}/etc = /usr/etc with prefix=/usr.
		-DCMAKE_INSTALL_SYSCONFDIR="${EPREFIX}/etc"
		-DP33R0X_ENABLE_NLS=$(usex nls ON OFF)
		-DP33R0X_BUILD_TESTS=$(usex test ON OFF)
	)
	cmake_src_configure
}

src_test() {
	cmake_src_test
}
