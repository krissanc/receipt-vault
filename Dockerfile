# The most cursed deployable stack we could assemble:
#   COBOL (1959) compiled by GnuCOBOL, serving HTTP one process per connection
#   via socat's fork loop. The container honours $PORT per the Limelite Deploy
#   docker runtime contract.
FROM debian:bookworm-slim

# Debian renamed the package across releases — accept either spelling.
RUN apt-get update \
    && (apt-get install -y --no-install-recommends gnucobol3 socat \
        || apt-get install -y --no-install-recommends gnucobol socat) \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app
COPY server.cob .
# Compile, then smoke-test the binary with an empty request (EOF tolerant).
RUN cobc -x -free -o server server.cob && { ./server </dev/null || true; } | head -3

ENV PORT=3000
EXPOSE 3000

# One COBOL process per connection. Mainframe CICS, eat your heart out.
CMD ["/bin/sh", "-c", "exec socat TCP-LISTEN:${PORT:-3000},reuseaddr,fork SYSTEM:/app/server"]
