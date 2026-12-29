FROM ubuntu:24.04

RUN apt-get update \
    && apt-get install -y --no-install-recommends curl libssl3t64 \
    && rm -rf /var/lib/apt/lists/* \
    && install -d -m 0700 -o 10001 -g 10001 /state

WORKDIR /app
COPY --chmod=0755 hemovane /app/
COPY LICENSE SOURCE_REVISION /app/
ENV HOME=/state
USER 10001:10001
EXPOSE 61209
ENTRYPOINT ["/app/hemovane"]
CMD ["--serve", "--bind", "0.0.0.0", "--port", "61209"]
