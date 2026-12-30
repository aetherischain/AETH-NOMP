#!/bin/sh
set -eu

config_root=/opt/config

initialize_config() {
    mkdir -p "$config_root/coins" "$config_root/pool_configs"

    for source in \
        /opt/aeth-nomp-defaults/config.json \
        /opt/aeth-nomp-defaults/coins/aetheris.json \
        /opt/aeth-nomp-defaults/pool_configs/aetheris.json
    do
        relative=${source#/opt/aeth-nomp-defaults/}
        target=$config_root/$relative
        if [ ! -e "$target" ]; then
            cp -n "$source" "$target"
        fi
    done
}

case "${1:-start}" in
    init)
        initialize_config
        exit 0
        ;;
    start)
        shift || true
        ;;
    *)
        exec "$@"
        ;;
esac

initialize_config
cd /opt/rmt-nomp
service redis-server start
exec node init.js
