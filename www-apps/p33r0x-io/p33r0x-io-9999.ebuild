# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit webapp git-r3

DESCRIPTION="The project website of the p33r0x P2P messenger"
HOMEPAGE="https://p33r0x.io"
EGIT_REPO_URI="https://github.com/p33r0x/p33r0x.io"

LICENSE="GPL-3+"
# webapp.eclass (GLEP 11): SLOT=${PVR}, IUSE+=vhosts, and
# DEPEND/RDEPEND+=app-admin/webapp-config are set on inherit.

pkg_setup() {
	webapp_pkg_setup
}

src_install() {
	webapp_src_preinst

	insinto "${MY_HTDOCSDIR#"${EPREFIX}"}"
	doins -r index.html css js img

	# The nginx site template: a server-config include with TLS, the
	# security headers, the CSP and the caching.
	webapp_server_configfile nginx "${S}"/nginx/p33r0x-io.conf

	dodoc README.md README.ru.md

	webapp_src_install
}

pkg_postinst() {
	webapp_pkg_postinst

	einfo ""
	einfo "The site is installed into the webservers docroot via 'webapp-config'."
	einfo "For the p33r0x.io vhost, e.g.:"
	einfo ""
	einfo "  ~# webapp-config -h p33r0x.io -d p33r0x-io -I p33r0x-io ${PV}"
	einfo ""
	einfo "The nginx site configuration ships with the package (a server-config"
	einfo "include); see 'man webapp-config' and the repository README."
	einfo ""
}
