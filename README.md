# p33r0x overlay

Build status: [![pkgcheck](https://github.com/p33r0x/p33r0x-overlay/actions/workflows/ci.yml/badge.svg)](https://github.com/p33r0x/p33r0x-overlay/actions/workflows/ci.yml)

Feel free to open issues or PRs.

## Usage

Add and enable this repository using `app-eselect/eselect-repository`:

```
eselect repository enable p33r0x
```

**or**

Manually add this to `/etc/portage/repos.conf/p33r0x.conf`:

```
[p33r0x]
location = /var/db/repos/p33r0x
sync-type = git
sync-uri = https://github.com/p33r0x/p33r0x-overlay.git
auto-sync = yes
```
