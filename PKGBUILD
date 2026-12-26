# Maintainer: Henry Lee <9251359+henrylee20@users.noreply.github.com>
pkgname=orca-server-bin
pkgver=1.4.323
pkgrel=1
pkgdesc='Headless Orca coding agent server with a CLI and systemd user service'
arch=('x86_64' 'aarch64')
url='https://github.com/stablyai/orca'
license=('MIT')
depends=('bash' 'coreutils' 'git' 'glibc' 'libgcc' 'libstdc++')
optdepends=('openssh: SSH access to Git remotes'
            'python-gobject: Linux desktop automation'
            'at-spi2-core: desktop accessibility for automation'
            'gtk3: desktop automation on X11'
            'gdk-pixbuf2: desktop screenshots for automation')
provides=("orca-server=$pkgver")
conflicts=('orca-server' 'orca-ide' 'stably-orca' 'stably-orca-bin' 'stably-orca-git'
           'onorca-bin' 'orca-ide-bin' 'orca-ade-bin')
# Preserve prebuilt Node, native modules and helper executables.
options=('!strip' '!debug')
_base="$url/releases/download/v$pkgver"
source=('orca-server.service' 'README.md')
source_x86_64=("orca-server-$pkgver-linux-x64.tar.gz::$_base/orca-server-linux-x64.tar.gz")
source_aarch64=("orca-server-$pkgver-linux-arm64.tar.gz::$_base/orca-server-linux-arm64.tar.gz")
sha256sums=('9df95fd932307afb8d03fc214d771d908a989cfc39c6089ca0e38c3a1a02a7d3'
            '751096d67f2f620a76dde9bfcc33fb574abe445e75f4e3a85c9d9f65c9137799')
sha256sums_x86_64=('ad32d7b57e9004c9cf1b7be5bdee18b1103ca2bc397a367e4735786ea8a17e9f')
sha256sums_aarch64=('4e90f1dcd88d111bd200f5fd83cd7dc5e239eb976b67750ef604988c0d647e71')

case "$CARCH" in
    x86_64) _cpu=x64 ;;
    aarch64) _cpu=arm64 ;;
esac

check() {
    cd "orca-server-$pkgver-linux-$_cpu"
    grep -Fx "orca $pkgver" VERSION
    grep -Fx "target linux-$_cpu-glibc" VERSION
    # Run the real bundled CLI without touching the build user's profile.
    export HOME="$srcdir/test-home" XDG_CONFIG_HOME="$srcdir/test-home/.config"
    unset ORCA_USER_DATA_PATH DISPLAY WAYLAND_DISPLAY
    mkdir -p "$HOME"
    [[ $(bin/orca-ide --version) == "$pkgver" ]]
    bin/orca-ide serve --help > "$srcdir/serve-help"
    grep -q -- '--refuse-public' "$srcdir/serve-help"
    bin/orca-ide pair --help | grep -F -- '--relay' >/dev/null
}

package() {
    local root="$pkgdir/opt/orca-server"
    install -d "$root" "$pkgdir/usr/bin"
    cp -a --no-preserve=ownership "orca-server-$pkgver-linux-$_cpu/." "$root/"
    ln -s /opt/orca-server/bin/orca-ide "$pkgdir/usr/bin/orca-ide"
    install -Dm644 orca-server.service "$pkgdir/usr/lib/systemd/user/orca-server.service"
    install -Dm644 README.md "$pkgdir/usr/share/doc/$pkgname/README.md"
    install -Dm644 "$root/LICENSE" "$pkgdir/usr/share/licenses/$pkgname/LICENSE"
}
