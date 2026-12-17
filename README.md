# DBO infrastructure

Infrastructure for the Digital Banking project.

## Compose projects

### DBO services and data infrastructure

`docker-compose.dbo.yml` starts PostgreSQL, Redis, Kafka, Authorization Server, Customer Profile Service, Account Balance Service, and API Gateway.

Account Balance Service is available on port `8282`. It connects to the `account_balance_db` PostgreSQL database, Kafka at `kafka:9092`, and the Authorization Server JWKS endpoint.

The `kafka-topic-init` one-shot Compose service creates the Kafka topics for Customer Profile Service and Account Balance Service after Kafka becomes healthy. It is idempotent, validates the partition count and replication factor of existing topics, and must complete successfully before either service starts. Customer Profile's incoming `customer-master-events` topic, its three retry topics, and both DLT topics use `cleanup.policy=delete` and a default `retention.ms=2592000000` (30 days). The Account Balance live updates topic and DLT also use 30 days. Account Balance snapshot data, control, and request topics use 7 days by default. Other application topics, including `profile-events`, use the broker default retention of 7 days unless explicitly configured otherwise. Topic creation and retention settings are maintained in `infrastructure/kafka/init-topics.sh`.

Customer Profile business-DLT records are persisted in the service's PostgreSQL `dlt_events` table. Deserialization-DLT records are currently logged and acknowledged, but are not persisted to PostgreSQL; their Kafka retention is therefore the available quarantine window (30 days by default).

Required topics for Customer Profile Service:

- `customer-master-events` — incoming ABS master-data events.
- `customer-master-events-retry-1000`, `customer-master-events-retry-2000`, `customer-master-events-retry-4000` — retry stages configured by `@RetryableTopic`.
- `customer-master-events-dlt` — business DLT.
- `customer-master-events-deserialization-dlt` — malformed-message quarantine.
- `profile-events` — profile domain events.

Required topics for Account Balance Service:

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
