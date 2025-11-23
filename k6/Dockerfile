FROM grafana/k6:latest

WORKDIR /scripts

# Copy test scripts
COPY scripts/ /scripts/

# Default command (can be overridden)
CMD ["run", "--out", "prometheus=namespace=k6,serverUrl=http://prometheus:9090/api/v1/ingest/prometheus", "/scripts/test-both-apps.js"]

