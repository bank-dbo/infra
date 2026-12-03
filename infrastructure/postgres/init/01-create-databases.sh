#!/bin/sh
set -e

create_service_db() {
    local db_name="$1"
    local db_user="$2"
    local db_password="$3"

    echo "Creating database: ${db_name}"

    psql \
        --username "$POSTGRES_USER" \
        --dbname postgres \
        --set=db="$db_name" \
        --set=db_user="$db_user" \
        --set=db_password="$db_password" \
        --set=ON_ERROR_STOP=1 <<'SQL'

SELECT format(
    'CREATE ROLE %I LOGIN PASSWORD %L',
    :'db_user',
    :'db_password'
) \gexec

SELECT format(
    'CREATE DATABASE %I OWNER %I',
    :'db',
    :'db_user'
) \gexec

SQL
}

create_service_db \
    customer_profile_db \
    customer_profile_user \
    "$CUSTOMER_PROFILE_DB_PASSWORD"

create_service_db \
    account_balance_db \
    account_balance_user \
    "$ACCOUNT_BALANCE_DB_PASSWORD"

create_service_db \
    transaction_history_db \
    transaction_history_user \
    "$TRANSACTION_HISTORY_DB_PASSWORD"

create_service_db \
    limits_db \
    limits_user \
    "$LIMITS_DB_PASSWORD"

create_service_db \
    credit_db \
    credit_user \
    "$CREDIT_DB_PASSWORD"
	
create_service_db \
    authorization_db \
    authorization_user \
    "$AUTHORIZATION_DB_PASSWORD"	

echo "All service databases created successfully."