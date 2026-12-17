# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

# python-any-r1 checks this at inherit time.
PYTHON_COMPAT=( python3_{12..15} )

inherit cmake git-r3 python-any-r1 webapp

DESCRIPTION="The documentation site of the p33r0x P2P messenger"
HOMEPAGE="https://p33r0x.dev"
EGIT_REPO_URI="https://github.com/p33r0x/p33r0x.dev"

LICENSE="GPL-3+"
# webapp.eclass (GLEP 11): SLOT=${PVR}, IUSE+=vhosts, and
# DEPEND/RDEPEND+=app-admin/webapp-config are set on inherit.

# The builder renders the documentation of the core and of the bot: their
# sources are cloned alongside (src_unpack), their Doxygen output is built
# (src_compile), and the core is staged for the bot's find_package.
BDEPEND="
	app-text/doxygen
	dev-build/cmake
	dev-lang/python:*
	dev-python/mistune
	dev-libs/openssl:=
	dev-cpp/yaml-cpp:=
	dev-db/sqlite:=
"

src_unpack() {
	git-r3_src_unpack

	EGIT_CHECKOUT_DIR="${WORKDIR}/p33r0x" \
		EGIT_REPO_URI="https://github.com/p33r0x/p33r0x" \
		git-r3_src_unpack
	EGIT_CHECKOUT_DIR="${WORKDIR}/p33r0x-irc-bot" \
		EGIT_REPO_URI="https://github.com/p33r0x/p33r0x-irc-bot" \
		git-r3_src_unpack
}

pkg_setup() {
	webapp_pkg_setup
	python_setup
}

# Both cmake projects are configured and built here, not in the separate
# phases: the bot's configure needs the core staged for find_package, and
# the staging needs the core built — the two projects interleave.
src_compile() {
	# The core: the full build (the library is staged for the bot's
	# find_package) plus the Doxygen output the site copies.
	CMAKE_USE_DIR="${WORKDIR}/p33r0x"
	BUILD_DIR="${WORKDIR}/p33r0x/build/dev"
	local -a mycmakeargs=(
		-DCMAKE_INSTALL_PREFIX="${WORKDIR}/core-prefix/usr"
		-DP33R0X_BUILD_TESTS=OFF
		-DP33R0X_ENABLE_NLS=OFF
	)
	cmake_src_configure
	cmake_src_compile
	cmake --build "${BUILD_DIR}" --target doc || die "core: doxygen failed"
	cmake --install "${BUILD_DIR}" || die "core: staging install failed"

	# The bot: the Doxygen output only (its configure needs the staged core).
	CMAKE_USE_DIR="${WORKDIR}/p33r0x-irc-bot"
	BUILD_DIR="${WORKDIR}/p33r0x-irc-bot/build/dev"
	local -a mycmakeargs=(
		-DCMAKE_PREFIX_PATH="${WORKDIR}/core-prefix/usr"
		-DP33R0X_BUILD_TESTS=OFF
	)
	cmake_src_configure
	cmake --build "${BUILD_DIR}" --target doc || die "bot: doxygen failed"

	# The site itself (the markdown docs + the Doxygen trees -> site/).
	"${EPYTHON}" "${S}"/build_site.py \
		--core "${WORKDIR}/p33r0x" --bot "${WORKDIR}/p33r0x-irc-bot" \
		--out "${WORKDIR}/site" \
		|| die "site: build failed"
}

src_install() {
	webapp_src_preinst

	pushd "${WORKDIR}/site" > /dev/null || die
	insinto "${MY_HTDOCSDIR#"${EPREFIX}"}"
	doins -r .
	popd > /dev/null || die

	# The nginx site template: a server-config include with TLS, the
	# security headers, the CSP and the caching.
	webapp_server_configfile nginx "${S}"/nginx/p33r0x-dev.conf

	dodoc README.md README.ru.md

	webapp_src_install
}

pkg_postinst() {
	webapp_pkg_postinst

	einfo ""
	einfo "The site is installed into the webservers docroot via 'webapp-config'."
	einfo "For the p33r0x.dev vhost, e.g.:"
	einfo ""
	einfo "  ~# webapp-config -h p33r0x.dev -d p33r0x-dev -I p33r0x-dev ${PV}"
	einfo ""
	einfo "The site includes the Doxygen API reference under api/ (the core) and"
	einfo "api-bot/ (the bot), in English and Russian. The nginx site"
	einfo "configuration ships with the package; see 'man webapp-config' and"
	einfo "the repository README."
	einfo ""
}
