# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit acct-user

DESCRIPTION="User for the p33r0x P2P messenger daemon"
KEYWORDS="~amd64"
ACCT_USER_ID=-1
ACCT_USER_GROUPS=( p33r0x )
# State directory for a future full node on the same host (e.g. the
# identity file); the relay itself needs no state.
ACCT_USER_HOME="/var/lib/p33r0x"

acct-user_add_deps
