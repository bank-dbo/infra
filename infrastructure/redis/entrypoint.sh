#!/bin/sh

set -eu

ACL_FILE="/data/users.acl"

# Р РЋР С•Р В·Р Т‘Р В°РЎвЂР С ACL-РЎвЂћР В°Р в„–Р В» РЎРѓ Р С•РЎвЂљР Т‘Р ВµР В»РЎРЉР Р…РЎвЂ№Р СР С‘ Р С—Р С•Р В»РЎРЉР В·Р С•Р Р†Р В°РЎвЂљР ВµР В»РЎРЏР СР С‘ РЎРѓР ВµРЎР‚Р Р†Р С‘РЎРѓР С•Р Р†.
# Р СџР В°РЎР‚Р С•Р В»Р С‘ Р Т‘Р С•Р В»Р В¶Р Р…РЎвЂ№ РЎРѓР С•РЎРѓРЎвЂљР С•РЎРЏРЎвЂљРЎРЉ Р С‘Р В· Р В±РЎС“Р С”Р Р† Р С‘ РЎвЂ Р С‘РЎвЂћРЎР‚.

case "${REDIS_ADMIN_PASSWORD}${PROFILE_REDIS_PASSWORD}${BALANCE_REDIS_PASSWORD}${HISTORY_REDIS_PASSWORD}${LIMITS_REDIS_PASSWORD}" in
    *[!a-zA-Z0-9]*)
        echo "Redis passwords must be alphanumeric"
        exit 1
        ;;
esac

cat > "$ACL_FILE" <<EOF
user default off

user admin on >${REDIS_ADMIN_PASSWORD} ~* &* +@all

user profile on >${PROFILE_REDIS_PASSWORD} ~profile:* +@read +@write +ping +info +eval +evalsha

user balance on >${BALANCE_REDIS_PASSWORD} ~balance:* +@read +@write +ping +info

user history on >${HISTORY_REDIS_PASSWORD} ~transactions:* +@read +@write +ping +info

user limits on >${LIMITS_REDIS_PASSWORD} ~limits:* +@read +@write +ping +info
EOF

chmod 600 "$ACL_FILE"

exec redis-server \
    --appendonly yes \
    --appendfsync everysec \
    --aclfile "$ACL_FILE"