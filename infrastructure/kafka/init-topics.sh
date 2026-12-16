#!/bin/sh
set -eu

BOOTSTRAP_SERVER="${KAFKA_BOOTSTRAP_SERVERS:-kafka:9092}"
PARTITIONS="${KAFKA_TOPIC_PARTITIONS:-3}"
REPLICATION_FACTOR="${KAFKA_TOPIC_REPLICATION_FACTOR:-1}"
SNAPSHOT_RETENTION_MS="${ACCOUNT_STATE_SNAPSHOT_RETENTION_MS:-604800000}"
DLT_RETENTION_MS="${CUSTOMER_PROFILE_DLT_RETENTION_MS:-2592000000}"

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

  description=$(/opt/kafka/bin/kafka-topics.sh \
    --bootstrap-server "$BOOTSTRAP_SERVER" \
    --describe \
    --topic "$topic")
  printf '%s\\n' "$description"

  if ! printf '%s\\n' "$description" | grep -Eq "PartitionCount: $PARTITIONS([[:space:]]|$)"; then
    echo "Topic $topic has an unexpected partition count; expected $PARTITIONS." >&2
    exit 1
  fi

  if ! printf '%s\\n' "$description" | grep -Eq "ReplicationFactor: $REPLICATION_FACTOR([[:space:]]|$)"; then
    echo "Topic $topic has an unexpected replication factor; expected $REPLICATION_FACTOR." >&2
    exit 1
  fi
}


configure_topic_retention() {
  topic="$1"
  retention_ms="$2"

  configure_topic_retention "customer-master-events-dlt" "$DLT_RETENTION_MS"
configure_topic_retention "customer-master-events-deserialization-dlt" "$DLT_RETENTION_MS"

configure_topic_retention "account-state-snapshot-data" "$SNAPSHOT_RETENTION_MS"

echo "Kafka application topics are ready."
