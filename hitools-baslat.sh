#!/bin/bash
# HiTools Delivery'yi Wine altında başlatır.
# Uygulama nginx'i başlatmak yerine sadece "nginx -s reload" gönderdiği için
# nginx önce burada başlatılıyor (zaten çalışıyorsa dokunulmuyor).

export WINEDEBUG=-all
BASE="$HOME/.wine/drive_c/Program Files/HiToolsDelivery"
NGINX_DIR="$BASE/userData/plugins/base/nginx"

if [ -x "$NGINX_DIR/nginx.exe" ] && ! pgrep -f 'nginx\.exe' >/dev/null; then
    (cd "$NGINX_DIR" && wine nginx.exe >/dev/null 2>&1 &)
    sleep 2
fi

cd "$BASE/client" && exec wine HiToolsDelivery.exe "$@"
