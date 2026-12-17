# Observability stack

The observability stack is intentionally separate from `docker-compose.dbo.yml`.

## Components

- Prometheus — scrapes application metrics.
- Grafana — dashboards and exploration UI.
- Loki — log storage (7-day retention for this local setup).
- Tempo — distributed trace storage with OTLP gRPC/HTTP ingestion.
- Grafana Alloy — discovers Docker containers and ships their logs to Loki.

## Prerequisites

Start the DBO stack first. It creates the external Docker network `bank-network`, which this Compose project joins to scrape application metrics and collect container logs.

Add the following variable to the root `.env` file (the same file used by the DBO Compose project):

```dotenv
GRAFANA_ADMIN_PASSWORD=replace-with-a-strong-local-password
TELEGRAM_BOT_TOKEN=replace-with-your-telegram-bot-token
TELEGRAM_CHAT_ID=replace-with-your-telegram-chat-id
```

Do not commit the real `.env` file.

## Start

From the repository root:

```powershell
docker compose -f .\docker-compose.observability.yml config --quiet
docker compose -f .\docker-compose.observability.yml up -d
```

## Local endpoints

- Grafana: http://localhost:3000
- Prometheus: http://localhost:9090
- Loki readiness: http://localhost:3100/ready
- Alloy UI: http://localhost:12345
- Tempo query API: http://localhost:3200
- Tempo OTLP gRPC: localhost:4317
- Tempo OTLP HTTP: http://localhost:4318

Grafana uses the `admin` username and the password from `GRAFANA_ADMIN_PASSWORD`. Prometheus, Loki, and Tempo are provisioned as Grafana data sources automatically.

Grafana Alerting is provisioned from `observability/grafana/provisioning/alerting`. Telegram credentials are passed to the Grafana container from the local `.env` file and are not stored in Git. Initial rules cover service availability, HTTP 5xx ratio, and HTTP p95 latency. The notification policy routes alerts to the Telegram contact point.

## Metrics

Initially, Prometheus scrapes `customer-profile-service:8281/actuator/prometheus`. Other DBO services should be added after their Actuator/Prometheus endpoints are enabled.

## Correlating requests in Loki

The `DBO — Request correlation` dashboard searches HTTP access logs from API Gateway, Customer Profile Service, and Account Balance Service in one view. Enter the `X-Correlation-Id` value in the dashboard's Correlation ID field to follow one business operation across the services.

API Gateway creates the ID when the incoming request does not contain a valid `X-Correlation-Id`, forwards it to the downstream service, and returns it in the response header. The two servlet services put the received value into Micrometer Baggage. Their logging pattern adds `trace_id`, `span_id`, and `correlation_id` to log lines; Gateway access logs include the same `correlation_id` explicitly.

The dashboard searches parsed log fields, not Loki stream labels, so correlation IDs are not indexed as high-cardinality labels. Loki retention for this local setup is 7 days.

## Data

The stack uses its own named volumes prefixed with `infra_observability_`, including `infra_observability_tempo_data`. It does not mount or modify PostgreSQL, Redis, or Kafka data volumes.

## Tracing

Tempo accepts OTLP traces over gRPC (`localhost:4317`) and HTTP (`http://localhost:4318`). Containers on `bank-network` should send traces to `tempo:4317` or `http://tempo:4318`. Application instrumentation is configured separately in each service.

## Security note

All web ports are bound to localhost. Alloy requires access to the Docker Engine socket to collect container logs. Access to the Docker socket is highly privileged; keep this stack on a trusted development machine.
