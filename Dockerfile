FROM localhost/judge0-compilers:all-8d0ebba AS runtime

USER root

ENV JUDGE0_HOMEPAGE="https://judge0.com"
LABEL homepage=$JUDGE0_HOMEPAGE

ENV JUDGE0_SOURCE_CODE="https://github.com/judge0/judge0"
LABEL source_code=$JUDGE0_SOURCE_CODE

ENV JUDGE0_MAINTAINER="Herman Zvonimir Došilović <hermanz.dosilovic@gmail.com>"
LABEL maintainer=$JUDGE0_MAINTAINER

RUN apt-get update && \
    apt-get install -y --no-install-recommends \
      build-essential ca-certificates cron libffi-dev libgmp-dev libpq-dev \
      libreadline-dev libssl-dev libyaml-dev pkg-config procps wget zip zlib1g-dev && \
    rm -rf /var/lib/apt/lists/*

ENV PATH="/opt/ruby/bin:$PATH"
ARG RUBY_VERSION=4.1.0
ARG RUBY_SHA256=26d71377347b7d8c608b562684ebdcd052737586da1b0891c4766ec65a6be2d3
RUN wget -q "https://cache.ruby-lang.org/pub/ruby/4.1/ruby-${RUBY_VERSION}.tar.gz" -O ruby.tar.gz && \
    echo "${RUBY_SHA256}  ruby.tar.gz" | sha256sum -c - && \
    tar -xzf ruby.tar.gz && \
    cd "ruby-${RUBY_VERSION}" && \
    ./configure --prefix=/opt/ruby --disable-install-doc --disable-yjit && \
    make -j"$(nproc)" && make install && \
    cd / && rm -rf "ruby-${RUBY_VERSION}" ruby.tar.gz && \
    gem install --no-document bundler:4.1.4

FROM runtime AS gems

EXPOSE 2358

WORKDIR /api

COPY Gemfile* ./
ENV BUNDLE_PATH=/opt/bundle
RUN BUNDLE_FROZEN=true bundle install

FROM gems AS production

ENV BUNDLE_FROZEN=true

RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends tzdata && \
    rm -rf /var/lib/apt/lists/*

COPY cron /etc/cron.d
RUN cat /etc/cron.d/* | crontab -

COPY . .
RUN ruby scripts/prepare-language-commands.rb && \
    install -d -o judge0 -g judge0 /home/judge0 /run/judge0 tmp log

USER judge0
ENTRYPOINT ["/api/docker-entrypoint.sh"]
CMD ["/api/scripts/server"]

ENV JUDGE0_FLAVOR=ce
ENV JUDGE0_VERSION="1.13.1"
LABEL version=$JUDGE0_VERSION

FROM production AS development

ENV BUNDLE_FROZEN=false
USER root
ARG JUDGE0_UID=1000
RUN if [ "$(id -u judge0)" != "$JUDGE0_UID" ]; then \
      if [ "$JUDGE0_UID" = "$(id -u ubuntu)" ]; then userdel ubuntu; fi && \
      usermod -u "$JUDGE0_UID" judge0 && chown -R judge0:judge0 tmp log /run/judge0; \
    fi
RUN apt-get update && apt-get install -y --no-install-recommends npm && \
    rm -rf /var/lib/apt/lists/* && npm install -g aglio@2.3.0
USER judge0

CMD ["sleep", "infinity"]
