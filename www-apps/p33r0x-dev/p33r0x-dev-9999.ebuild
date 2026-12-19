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
# sources are cloned alongside (src_unpack) and their Doxygen output is
# built doc-only (P33R0X_DOCS_ONLY — no dependency checks, nothing
# compiled), so the build needs doxygen and nothing else from the projects.
BDEPEND="
	app-text/doxygen
	dev-build/cmake
	dev-lang/python:*
	dev-python/mistune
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
# eclass; both are configured doc-only (P33R0X_DOCS_ONLY: no dependency
# checks, no build targets), the core in src_configure and the bot in
# src_compile.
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
	# The core, doc-only: no dependency checks, no build targets — only the
	# Doxygen targets the site copies. (The bot's configure is in
	# src_compile — see the comment above.)
	CMAKE_USE_DIR="${WORKDIR}/p33r0x-src"
	BUILD_DIR="${WORKDIR}/p33r0x-src/build/dev"
	local -a mycmakeargs=(
		-DP33R0X_DOCS_ONLY=ON
	)
	cmake_src_configure
}

src_compile() {
	# The core: the Doxygen targets only (doc-only configure — nothing is
	# compiled, nothing is installed).
	BUILD_DIR="${WORKDIR}/p33r0x-src/build/dev"
	cmake --build "${BUILD_DIR}" --target doc || die "core: doxygen failed"

	# The bot: configured doc-only here, the Doxygen targets only.
	CMAKE_USE_DIR="${WORKDIR}/p33r0x-irc-bot-src"
	BUILD_DIR="${WORKDIR}/p33r0x-irc-bot-src/build/dev"
	local -a mycmakeargs=(
		-DP33R0X_DOCS_ONLY=ON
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
