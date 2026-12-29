#!/usr/bin/env bash
# save-hash.sh: Prüfsumme des echten Spielstandordners, um Änderungen durch Testsitzungen auszuschließen
d="$(cygpath "$LOCALAPPDATA")/SurrounDead/Saved"
[ -d "$d" ] && (cd "$d" && find . -type f -print0 | sort -z | xargs -0 md5sum | md5sum | cut -c1-32) || echo "kein Ordner"
