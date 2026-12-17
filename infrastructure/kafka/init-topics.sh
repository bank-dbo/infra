#!/bin/sh
set -eu

BOOTSTRAP_SERVER="${KAFKA_BOOTSTRAP_SERVERS:-kafka:9092}"
PARTITIONS="${KAFKA_TOPIC_PARTITIONS:-3}"
REPLICATION_FACTOR="${KAFKA_TOPIC_REPLICATION_FACTOR:-1}"

ACCOUNT_STATE_LIVE_RETENTION_MS="${ACCOUNT_STATE_LIVE_RETENTION_MS:-2592000000}"
ACCOUNT_STATE_DLT_RETENTION_MS="${ACCOUNT_STATE_DLT_RETENTION_MS:-2592000000}"
ACCOUNT_STATE_SNAPSHOT_RETENTION_MS="${ACCOUNT_STATE_SNAPSHOT_RETENTION_MS:-604800000}"
ACCOUNT_STATE_SNAPSHOT_CONTROL_RETENTION_MS="${ACCOUNT_STATE_SNAPSHOT_CONTROL_RETENTION_MS:-604800000}"
ACCOUNT_STATE_SNAPSHOT_REQUEST_RETENTION_MS="${ACCOUNT_STATE_SNAPSHOT_REQUEST_RETENTION_MS:-604800000}"
CUSTOMER_MASTER_EVENTS_RETENTION_MS="${CUSTOMER_MASTER_EVENTS_RETENTION_MS:-2592000000}"
CUSTOMER_PROFILE_DLT_RETENTION_MS="${CUSTOMER_PROFILE_DLT_RETENTION_MS:-2592000000}"

validate_positive_integer() {
  name="$1"
  value="$2"
  case "$value" in
    ''|*[!0-9]*|0)
      echo "$name must be a positive integer in milliseconds; got '$value'." >&2
      exit 1
      ;;
  esac
}

validate_positive_integer KAFKA_TOPIC_PARTITIONS "$PARTITIONS"
validate_positive_integer KAFKA_TOPIC_REPLICATION_FACTOR "$REPLICATION_FACTOR"
validate_positive_integer ACCOUNT_STATE_LIVE_RETENTION_MS "$ACCOUNT_STATE_LIVE_RETENTION_MS"
validate_positive_integer ACCOUNT_STATE_DLT_RETENTION_MS "$ACCOUNT_STATE_DLT_RETENTION_MS"
validate_positive_integer ACCOUNT_STATE_SNAPSHOT_RETENTION_MS "$ACCOUNT_STATE_SNAPSHOT_RETENTION_MS"
validate_positive_integer ACCOUNT_STATE_SNAPSHOT_CONTROL_RETENTION_MS "$ACCOUNT_STATE_SNAPSHOT_CONTROL_RETENTION_MS"
validate_positive_integer ACCOUNT_STATE_SNAPSHOT_REQUEST_RETENTION_MS "$ACCOUNT_STATE_SNAPSHOT_REQUEST_RETENTION_MS"
validate_positive_integer CUSTOMER_MASTER_EVENTS_RETENTION_MS "$CUSTOMER_MASTER_EVENTS_RETENTION_MS"
validate_positive_integer CUSTOMER_PROFILE_DLT_RETENTION_MS "$CUSTOMER_PROFILE_DLT_RETENTION_MS"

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
  printf '%s\n' "$description"

  if ! printf '%s\n' "$description" | grep -Eq "PartitionCount: $PARTITIONS([[:space:]]|$)"; then
    echo "Topic $topic has an unexpected partition count; expected $PARTITIONS." >&2
    exit 1
  fi

  if ! printf '%s\n' "$description" | grep -Eq "ReplicationFactor: $REPLICATION_FACTOR([[:space:]]|$)"; then
    echo "Topic $topic has an unexpected replication factor; expected $REPLICATION_FACTOR." >&2
    exit 1
  fi
}

configure_topic_retention() {
  topic="$1"
  retention_ms="$2"
  echo "Configuring retention for $topic: ${retention_ms}ms"

  /opt/kafka/bin/kafka-configs.sh \
    --bootstrap-server "$BOOTSTRAP_SERVER" \
    --entity-type topics \
    --entity-name "$topic" \
    --alter \
    --add-config "retention.ms=$retention_ms"

  config=$(/opt/kafka/bin/kafka-configs.sh \
    --bootstrap-server "$BOOTSTRAP_SERVER" \
    --entity-type topics \
    --entity-name "$topic" \
    --describe)
  printf '%s\n' "$config"

  if ! printf '%s\n' "$config" | grep -Eq "retention.ms=$retention_ms([,[:space:]]|$)"; then
    echo "Topic $topic retention verification failed; expected retention.ms=$retention_ms." >&2
    exit 1
  fi
}

configure_snapshot_data_topic() {
  topic="account-state-snapshot-data"
  retention_ms="$ACCOUNT_STATE_SNAPSHOT_RETENTION_MS"
  echo "Configuring snapshot data topic: cleanup.policy=delete, retention.ms=${retention_ms}"

  /opt/kafka/bin/kafka-configs.sh \
    --bootstrap-server "$BOOTSTRAP_SERVER" \
    --entity-type topics \
    --entity-name "$topic" \
    --alter \
    --add-config "cleanup.policy=delete,retention.ms=$retention_ms"

  config=$(/opt/kafka/bin/kafka-configs.sh \
    --bootstrap-server "$BOOTSTRAP_SERVER" \
    --entity-type topics \
    --entity-name "$topic" \
    --describe)
  printf '%s\n' "$config"

  if ! printf '%s\n' "$config" | grep -Eq "cleanup.policy=delete([,[:space:]]|$)"; then
    echo "Topic $topic must use cleanup.policy=delete." >&2
    exit 1
  fi
  if ! printf '%s\n' "$config" | grep -Eq "retention.ms=$retention_ms([,[:space:]]|$)"; then
    echo "Topic $topic retention verification failed; expected retention.ms=$retention_ms." >&2
    exit 1
  fi
}

# Customer Profile topics.
create_topic "customer-master-events"
create_topic "customer-master-events-retry-1000"
create_topic "customer-master-events-retry-2000"
create_topic "customer-master-events-retry-4000"
create_topic "customer-master-events-dlt"
create_topic "customer-master-events-deserialization-dlt"
create_topic "profile-events"

configure_topic_retention "customer-master-events" "$CUSTOMER_MASTER_EVENTS_RETENTION_MS"
configure_topic_retention "customer-master-events-retry-1000" "$CUSTOMER_MASTER_EVENTS_RETENTION_MS"
configure_topic_retention "customer-master-events-retry-2000" "$CUSTOMER_MASTER_EVENTS_RETENTION_MS"
configure_topic_retention "customer-master-events-retry-4000" "$CUSTOMER_MASTER_EVENTS_RETENTION_MS"
configure_topic_retention "customer-master-events-dlt" "$CUSTOMER_PROFILE_DLT_RETENTION_MS"
configure_topic_retention "customer-master-events-deserialization-dlt" "$CUSTOMER_PROFILE_DLT_RETENTION_MS"

# Account Balance live projection and snapshot protocol topics.
create_topic "account-state-updates"
create_topic "account-state-updates.DLT"
create_topic "account-state-snapshot-requests"
create_topic "account-state-snapshot-data"
create_topic "account-state-snapshot-control"

configure_topic_retention "account-state-updates" "$ACCOUNT_STATE_LIVE_RETENTION_MS"
configure_topic_retention "account-state-updates.DLT" "$ACCOUNT_STATE_DLT_RETENTION_MS"
configure_topic_retention "account-state-snapshot-requests" "$ACCOUNT_STATE_SNAPSHOT_REQUEST_RETENTION_MS"
configure_snapshot_data_topic
configure_topic_retention "account-state-snapshot-control" "$ACCOUNT_STATE_SNAPSHOT_CONTROL_RETENTION_MS"

echo "Kafka application topics are ready."
