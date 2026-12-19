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
	dev-libs/spdlog:=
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

# The cmake eclass exports src_prepare/src_configure/src_compile as the
# phase defaults (EXPORT_FUNCTIONS), but this ebuild's ${S} is the
# docs-site repo — not a cmake project. The core and the bot are built
# from copies of their clones (src_prepare), each prepared through the
# eclass; the core is configured in src_configure, and the bot's configure
# waits for src_compile (its find_package needs the core installed, and
# the staging needs the core built).
src_prepare() {
	# The build sources are copies: each project is prepared and built from
	# its own tree, the clones stay pristine. cmake_src_prepare sanitises
	# the project's CMake files and arms the guard cmake_src_configure
	# checks (_CMAKE_PREPARE_HAS_RUN).
	cp -a "${WORKDIR}/p33r0x" "${WORKDIR}/p33r0x-src" || die
	cp -a "${WORKDIR}/p33r0x-irc-bot" "${WORKDIR}/p33r0x-irc-bot-src" || die

	CMAKE_USE_DIR="${WORKDIR}/p33r0x-src"
	cmake_src_prepare
	CMAKE_USE_DIR="${WORKDIR}/p33r0x-irc-bot-src"
	cmake_src_prepare
}

src_configure() {
	# The core. (The bot's configure is in src_compile — see the comment
	# above.)
	CMAKE_USE_DIR="${WORKDIR}/p33r0x-src"
	BUILD_DIR="${WORKDIR}/p33r0x-src/build/dev"
	local -a mycmakeargs=(
		-DCMAKE_INSTALL_PREFIX="${WORKDIR}/core-prefix/usr"
		-DP33R0X_BUILD_TESTS=OFF
		-DP33R0X_ENABLE_NLS=OFF
	)
	cmake_src_configure
}

src_compile() {
	# The core: the full build (the library is staged for the bot's
	# find_package) plus the Doxygen target the site copies.
	BUILD_DIR="${WORKDIR}/p33r0x-src/build/dev"
	cmake_src_compile
	cmake --build "${BUILD_DIR}" --target doc || die "core: doxygen failed"
	cmake --install "${BUILD_DIR}" || die "core: staging install failed"

	# The bot: configured here (its find_package needs the staged core),
	# the Doxygen target only.
	CMAKE_USE_DIR="${WORKDIR}/p33r0x-irc-bot-src"
	BUILD_DIR="${WORKDIR}/p33r0x-irc-bot-src/build/dev"
	local -a mycmakeargs=(
		-DCMAKE_PREFIX_PATH="${WORKDIR}/core-prefix/usr"
		-DP33R0X_BUILD_TESTS=OFF
	)
	cmake_src_configure
	cmake --build "${BUILD_DIR}" --target doc || die "bot: doxygen failed"

	# The site itself (the markdown docs + the Doxygen trees -> site/).
	"${EPYTHON}" "${S}"/build_site.py \
		--core "${WORKDIR}/p33r0x-src" \
		--bot "${WORKDIR}/p33r0x-irc-bot-src" \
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
