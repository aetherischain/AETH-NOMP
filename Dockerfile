FROM theretromike/rmt-nomp@sha256:8c9400002a068999975f2fb211905d98bb6faa7f2f58d0a2e54e5001eb746a86

LABEL org.opencontainers.image.source="https://github.com/aetherischain/AETH-NOMP" \
    org.opencontainers.image.base.digest="sha256:8c9400002a068999975f2fb211905d98bb6faa7f2f58d0a2e54e5001eb746a86" \
    org.opencontainers.image.upstream.config.revision="e4767a61b5038f8256316e6cb642029d70be7f23"

COPY docker/config.json /opt/aeth-nomp-defaults/config.json
COPY coins/aetheris.json /opt/aeth-nomp-defaults/coins/aetheris.json
COPY pool_configs/aetheris.example.json /opt/aeth-nomp-defaults/pool_configs/aetheris.json
COPY patches/rmt-nomp-stratum-aetheris-blockhash.patch /tmp/aetheris-blockhash.patch
COPY docker/entrypoint.sh /usr/local/bin/aeth-nomp-entrypoint

RUN git -C /opt/rmt-nomp/node_modules/stratum-pool apply --check /tmp/aetheris-blockhash.patch \
    && git -C /opt/rmt-nomp/node_modules/stratum-pool apply /tmp/aetheris-blockhash.patch \
    && rm /tmp/aetheris-blockhash.patch \
    && chmod 0755 /usr/local/bin/aeth-nomp-entrypoint

ENTRYPOINT ["/usr/local/bin/aeth-nomp-entrypoint"]
CMD ["start"]
