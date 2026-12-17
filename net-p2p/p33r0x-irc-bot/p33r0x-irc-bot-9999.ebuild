# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake git-r3

DESCRIPTION="IRC rendezvous bot for the p33r0x P2P messenger"
HOMEPAGE="https://github.com/p33r0x/p33r0x-irc-bot"
EGIT_REPO_URI="https://github.com/p33r0x/p33r0x-irc-bot"

LICENSE="GPL-3+"
SLOT="0"
IUSE="test"

BDEPEND="
	test? ( dev-cpp/gtest )
"
DEPEND="
	net-p2p/p33r0x:0/0=
	dev-db/sqlite:=
	dev-cpp/yaml-cpp:=
"
RDEPEND="${DEPEND}"

RESTRICT="!test? ( test )"

src_configure() {
	local mycmakeargs=(
		# FHS: config files go to /etc, not /usr/etc. cmake.eclass does not
		# set SYSCONFDIR, and GNUInstallDirs would default it to
		# ${prefix}/etc = /usr/etc with prefix=/usr.
		-DCMAKE_INSTALL_SYSCONFDIR="${EPREFIX}/etc"
		-DP33R0X_BUILD_TESTS=$(usex test ON OFF)
	)
	cmake_src_configure
}

src_test() {
	cmake_src_test
}
