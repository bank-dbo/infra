# DBO infrastructure

Infrastructure for the Digital Banking project.

## Compose projects

### DBO services and data infrastructure

`docker-compose.dbo.yml` starts PostgreSQL, Redis, Kafka, Authorization Server, Customer Profile Service, Account Balance Service, and API Gateway.

Account Balance Service is available on port `8282`. It connects to the `account_balance_db` PostgreSQL database, Kafka at `kafka:9092`, and the Authorization Server JWKS endpoint.

The `kafka-topic-init` one-shot Compose service creates the Account Balance Service topics after Kafka becomes healthy. It is idempotent and must complete successfully before Account Balance Service starts. The snapshot data topic is configured with `cleanup.policy=delete` and `retention.ms=604800000` (7 days). Topic creation settings are maintained in `infrastructure/kafka/init-topics.sh`.

Required topics:

- `account-state-updates` — live ABS events; three partitions.
- `account-state-updates.DLT` — DLT; same partition count as the live topic (three).
- `account-state-snapshot-requests` — DBO snapshot requests.
- `account-state-snapshot-data` — snapshot records; `cleanup.policy=delete` and retention long enough for snapshot import and recovery.
- `account-state-snapshot-control` — snapshot lifecycle messages and manifests.

The local Kafka broker is single-node, so the replication factor for these topics is `1`. Snapshot topic partition counts must be consistent with the DBO snapshot manifest contract. See the [Account Balance Service Kafka contract](https://github.com/bank-dbo/account-balance-service/blob/main/docs/snapshot-kafka-contract.md) for message formats and processing requirements.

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
