FROM kong:3.9.3-ubuntu@sha256:12972ce1ab6396083e56e7d46fce084836c98cc819344bef44a1f583ec3ab191

USER root

COPY plugins /usr/local/share/lua/5.1/kong/plugins/
COPY resty/session/storage /usr/local/share/lua/5.1/resty/session/storage/
COPY sentinel.lua /usr/local/share/lua/5.1/sentinel.lua

RUN chown -R 100:65533 /usr/local/share/lua/5.1/kong/plugins/ /usr/local/share/lua/5.1/resty/session/storage/ /usr/local/share/lua/5.1/sentinel.lua

#hadolint ignore=DL3018,DL3008,SC2035
RUN apt-get update && apt-get install -y git wget --no-install-recommends && \
    wget --quiet https://luarocks.org/manifests/cdbattags/lua-resty-jwt-0.4.0-1.rockspec && \
    wget --quiet https://luarocks.org/manifests/hanszandbelt/lua-resty-openidc-1.9.1-1.rockspec && \
    wget --quiet https://luarocks.org/manifests/pintsized/lua-resty-redis-connector-0.11.0-0.rockspec && \
    luarocks install lua-resty-jwt-0.4.0-1.rockspec && \
    luarocks install lua-resty-openidc-1.9.1-1.rockspec && \
    luarocks install lua-resty-redis-connector-0.11.0-0.rockspec && \
    rm -f *.rockspec && \
    apt-get remove -y git && \
    apt-get autoremove -y && \
    rm -rf /var/cache/apt/*

USER kong
