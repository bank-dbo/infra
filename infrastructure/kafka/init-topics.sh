#!/bin/sh
set -eu

BOOTSTRAP_SERVER="${KAFKA_BOOTSTRAP_SERVERS:-kafka:9092}"
PARTITIONS="${KAFKA_TOPIC_PARTITIONS:-3}"
REPLICATION_FACTOR="${KAFKA_TOPIC_REPLICATION_FACTOR:-1}"
SNAPSHOT_RETENTION_MS="${ACCOUNT_STATE_SNAPSHOT_RETENTION_MS:-604800000}"

create_topic() {
  topic="$1"
  echo "Ensuring Kafka topic: $topic"
  /opt/kafka/bin/kafka-topics.sh \
    --bootstrap-server "$BOOTSTRAP_SERVER" \
    --create \
    --if-not-exists \
    --topic "$topic" \
    --partitions "$PARTITIONS" \
    --replication-factor "$REPLICATION_FACTOR"
}

create_topic "account-state-updates"
create_topic "account-state-updates.DLT"
create_topic "account-state-snapshot-requests"
create_topic "account-state-snapshot-data"
create_topic "account-state-snapshot-control"

/opt/kafka/bin/kafka-configs.sh \
  --bootstrap-server "$BOOTSTRAP_SERVER" \
  --entity-type topics \
  --entity-name "account-state-snapshot-data" \
  --alter \
  --add-config "cleanup.policy=delete,retention.ms=$SNAPSHOT_RETENTION_MS"

echo "Kafka application topics are ready."
