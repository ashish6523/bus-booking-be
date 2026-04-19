#!/bin/sh
# Parse and normalize the database URL for Spring Boot / JDBC
# Handles both postgresql:// and jdbc:postgresql:// URI formats,
# including embedded credentials (user:pass@host syntax)

if [ -n "$SPRING_DATASOURCE_URL" ]; then
  # Strip jdbc: prefix if present so we can parse uniformly
  RAW_URL="$SPRING_DATASOURCE_URL"
  case "$RAW_URL" in
    jdbc:*) RAW_URL="${RAW_URL#jdbc:}" ;;
  esac

  # RAW_URL is now: postgresql://[user:pass@]host[:port]/dbname[?params]
  # Extract scheme (e.g. postgresql)
  SCHEME="${RAW_URL%%://*}"
  # Everything after scheme://
  AFTER_SCHEME="${RAW_URL#*://}"

  # Check if credentials are embedded (contains @ before first /)
  BEFORE_SLASH="${AFTER_SCHEME%%/*}"
  if echo "$BEFORE_SLASH" | grep -q "@"; then
    # Has embedded credentials: user:pass@host:port
    USERINFO="${BEFORE_SLASH%@*}"
    HOSTPORT="${BEFORE_SLASH#*@}"
    DB_USER="${USERINFO%%:*}"
    DB_PASS="${USERINFO#*:}"
    DBNAME="${AFTER_SCHEME#*/}"
    # Build clean JDBC URL without embedded credentials
    CLEAN_JDBC_URL="jdbc:${SCHEME}://${HOSTPORT}/${DBNAME}"
    # Only override if not already set externally
    export SPRING_DATASOURCE_URL="$CLEAN_JDBC_URL"
    if [ -z "$SPRING_DATASOURCE_USERNAME" ] || [ "$SPRING_DATASOURCE_USERNAME" = "postgres" ]; then
      export SPRING_DATASOURCE_USERNAME="$DB_USER"
    fi
    if [ -z "$SPRING_DATASOURCE_PASSWORD" ]; then
      export SPRING_DATASOURCE_PASSWORD="$DB_PASS"
    fi
  else
    # No embedded credentials — just ensure jdbc: prefix
    export SPRING_DATASOURCE_URL="jdbc:${SCHEME}://${AFTER_SCHEME}"
  fi
fi

exec java -jar /app/app.jar
