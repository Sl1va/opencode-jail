FROM golang:1.26-bookworm AS builder

WORKDIR /src

ARG GOST_VERSION=v3.3.3
RUN git clone --depth 1 --branch ${GOST_VERSION} https://github.com/go-gost/gost.git .
RUN CGO_ENABLED=0 go build -trimpath -ldflags="-s -w" -o /out/gost ./cmd/gost

FROM alpine:latest
RUN apk add --no-cache ca-certificates tzdata
COPY --from=builder /out/gost /usr/local/bin/gost

