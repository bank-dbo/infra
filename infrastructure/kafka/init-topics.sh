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

create_topic "customer-master-events"
create_topic "customer-master-events-retry-1000"
create_topic "customer-master-events-retry-2000"
create_topic "customer-master-events-retry-4000"
create_topic "customer-master-events-dlt"
create_topic "customer-master-events-deserialization-dlt"
create_topic "profile-events"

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
