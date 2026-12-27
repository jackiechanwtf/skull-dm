#!/bin/sh
# Для облачных сред (Codex, Claude): ставит rojo и lune в tools/. Нужен доступ к github.com
set -eu
cd "$(dirname "$0")/.."
mkdir -p tools
fetch() {
	curl -fsSL -o tools/dl.zip "$1"
	echo "$2  tools/dl.zip" | sha256sum -c - >/dev/null
	unzip -oq tools/dl.zip -d tools
	rm tools/dl.zip
}
[ -x tools/rojo ] || fetch https://github.com/rojo-rbx/rojo/releases/download/v7.7.1/rojo-7.7.1-linux-x86_64.zip 00feb4fa0829a1dd72b49df2639da519a352bfe13cadcd83969e2ba2bb5693c4
[ -x tools/lune ] || fetch https://github.com/lune-org/lune/releases/download/v0.10.4/lune-0.10.4-linux-x86_64.zip ffba0bd404ae078c9543ef5ac12479938a741aab255768a11a08517ae963b288
chmod +x tools/rojo tools/lune
echo OK
