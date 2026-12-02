FROM ghcr.io/pnpm/pnpm:12.24.0-alpine AS pnpm

FROM node:26-alpine AS runner

ENV PNPM_HOME="/pnpm"
ENV PATH="$PNPM_HOME/bin:$PATH"

# hadolint ignore=DL3018
RUN apk update && \
  apk upgrade && \
  apk add --update --no-cache tzdata && \
  cp /usr/share/zoneinfo/Asia/Tokyo /etc/localtime && \
  echo "Asia/Tokyo" > /etc/timezone && \
  apk del tzdata

COPY --from=pnpm /opt/pnpm /opt/pnpm
RUN ln -s /opt/pnpm/pnpm /usr/local/bin/pnpm

# renovate: datasource=github-releases depName=WorksApplications/SudachiDict versioning=loose
ENV SUDACHI_DICT_VERSION=v20261015

# sudachi-wasm333 は sudachi.rs 0.6 系の旧形式の辞書だけを読める。v1/ 配下や GitHub のリリースの辞書は読めない。
RUN wget -q -O /tmp/sudachi-dict.zip "https://d2ej7fkh96fzlu.cloudfront.net/sudachidict/sudachi-dictionary-${SUDACHI_DICT_VERSION#v}-core.zip" && \
  mkdir -p /opt/sudachi && \
  unzip -q -j /tmp/sudachi-dict.zip "*/system_core.dic" -d /opt/sudachi && \
  rm /tmp/sudachi-dict.zip && \
  test -s /opt/sudachi/system_core.dic

ENV SUDACHI_DICT_PATH=/opt/sudachi/system_core.dic

WORKDIR /app

COPY pnpm-lock.yaml package.json pnpm-workspace.yaml ./

# sudachi-wasm333 が同梱する辞書は使わないため、層に残らないよう同じ RUN で消す。
RUN --mount=type=cache,id=pnpm,target=/pnpm/store \
  --mount=type=cache,id=pnpm-metadata,target=/root/.cache/pnpm \
  pnpm fetch && \
  pnpm install --frozen-lockfile --offline && \
  rm -rf node_modules/.pnpm/sudachi-wasm333@*/node_modules/sudachi-wasm333/resources

COPY tsconfig.json ./
COPY src src

COPY scripts/check-sudachi-dict.mjs scripts/check-sudachi-dict.mjs
RUN node scripts/check-sudachi-dict.mjs

COPY assets /assets

ENV NODE_ENV=production
ENV CONFIG_PATH=/data/config.json
ENV DATA_DIR=/data
ENV LOG_DIR=/data/logs
ENV ASSETS_DIR=/assets

VOLUME [ "/data" ]

ENTRYPOINT [ "pnpm", "start" ]
