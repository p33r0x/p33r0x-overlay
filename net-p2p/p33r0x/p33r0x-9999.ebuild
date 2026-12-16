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
"
RDEPEND="${DEPEND}"

RESTRICT="!test? ( test )"

src_configure() {
	local mycmakeargs=(
		-DP33R0X_ENABLE_NLS=$(usex nls ON OFF)
		-DP33R0X_BUILD_TESTS=$(usex test ON OFF)
	)
	cmake_src_configure
}

src_test() {
	cmake_src_test
}
