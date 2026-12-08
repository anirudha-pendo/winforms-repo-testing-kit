#!/usr/bin/env bash
# Builds the .NET Framework 4.7.2 solution with Mono's xbuild.
# The extra references work around Mono's compiler being stricter than Visual Studio's Roslyn about
# indirectly used assemblies (CS0012 for EntityFramework and Gymcim.Core). No project files are edited.
set -euo pipefail
source "$(dirname "$0")/env.sh"
cd "$GYMCIM_DIR"

EF="$GYMCIM_DIR/packages/EntityFramework.6.4.4/lib/net45"
CORE="$GYMCIM_DIR/Gymcim.Core/bin/Debug"
build() {
  xbuild Gymcim.sln /p:Configuration=Debug "/p:ReferencePath=$EF%3B$CORE" \
    "/p:AdditionalExplicitAssemblyReferences=System.Core%3BEntityFramework%3BGymcim.Core" > /tmp/xbuild.log 2>&1
}
# Gymcim.Core must exist before the reference path to it resolves, so a clean tree may need two passes.
build || build || { grep -E "error" /tmp/xbuild.log | sort -u | head -20; echo "Build failed; full log in /tmp/xbuild.log"; exit 1; }

OUT="$GYMCIM_DIR/Gymcim.FormUI/bin/Debug"
ls "$OUT/Gymcim.FormUI.exe" >/dev/null
echo "Built $OUT/Gymcim.FormUI.exe"
ls "$OUT" | grep -i pendo || echo "(no Pendo assemblies in output: this branch does not reference the SDK)"
