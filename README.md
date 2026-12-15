# DBO infrastructure

Infrastructure for the Digital Banking project.

## Compose projects

### DBO services and data infrastructure

`docker-compose.dbo.yml` starts PostgreSQL, Redis, Kafka, Authorization Server, Customer Profile Service, and API Gateway. It also runs the one-shot `kafka-topic-init` service after Kafka becomes healthy. The initializer idempotently creates `account-state-updates` and `account-state-updates.DLT` with three partitions and replication factor 1. It does not modify existing topics.

### Observability

`docker-compose.observability.yml` starts a separate monitoring and logging stack:

- Prometheus — application metrics.
- Grafana — dashboards and exploration.
- Loki — centralized logs.
- Grafana Alloy — Docker container log collection.

The observability project joins the external `bank-network` created by the DBO Compose project. Start DBO first.

See [observability/README.md](observability/README.md) for setup, endpoints, and local configuration.

## Safety

The Compose projects use separate data volumes. Do not use `docker compose down -v` for routine shutdowns.
