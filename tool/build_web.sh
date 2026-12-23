#!/bin/bash
# Builds the web app for badel.adham.no/app/ into build/web (run in Git Bash).
#
#   bash tool/build_web.sh          build, then stamp
#   bash tool/build_web.sh --stamp  only stamp an existing build
set -e
cd "$(dirname "$0")/.."
if [ "$1" != "--stamp" ]; then
  MSYS_NO_PATHCONV=1 MSYS2_ARG_CONV_EXCL='*' flutter build web --release --base-href /app/ --no-web-resources-cdn --no-wasm-dry-run
fi
find build/web \( -name '*.symbols' -o -name '.last_build_id' -o -name '*.js.map' \) -delete
# Put the version in the script addresses, so browsers that kept the old files
# load the new ones straight away.
v=$(sha256sum build/web/main.dart.js | cut -c1-12)
sed -i -E "s/\"mainJsPath\":\"main\.dart\.js[^\"]*\"/\"mainJsPath\":\"main.dart.js?v=$v\"/" build/web/flutter_bootstrap.js
sed -i -E "s/src=\"flutter_bootstrap\.js[^\"]*\"/src=\"flutter_bootstrap.js?v=$v\"/" build/web/index.html
# Same for icons, fonts and pictures: their folder is named after what is in it.
if [ -d build/web/assets ]; then
  rm -rf build/web/a-*
  a="a-$(cd build/web/assets && find . -type f -print0 | sort -z | xargs -0 sha256sum | sha256sum | cut -c1-12)"
  mkdir "build/web/$a" && mv build/web/assets "build/web/$a/assets"
  sed -i -E "/config: \{assetBase:/d; s#^_flutter\.loader\.load\(\{#&\n  config: {assetBase: '/app/$a/'},#" build/web/flutter_bootstrap.js
  grep -q "assetBase: '/app/$a/'" build/web/flutter_bootstrap.js
fi
grep -q "main.dart.js?v=$v" build/web/flutter_bootstrap.js && grep -q "flutter_bootstrap.js?v=$v" build/web/index.html
echo "build/web is ready, version $v"
