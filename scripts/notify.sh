#!/bin/bash
# =============================================================================
# Deployment Notification Script
# =============================================================================
# Sends a deployment summary notification. Supports multiple channels:
#   - Pipeline log output (always)
#   - Webhook (Slack, Teams, etc.) if WEBHOOK_URL is set
#
# DBA ANALOGY: Like sending an email after a maintenance window saying
# "the change was applied successfully" — but automated.
#
# Usage:
#   ./notify.sh --status "success" --environment "dev" \
#       --migration "V001__create_customers_table.sql" \
#       --message "Migration completed"
# =============================================================================

# Parse arguments
STATUS="unknown"
ENVIRONMENT="unknown"
MIGRATION="unknown"
MESSAGE=""

while [[ $# -gt 0 ]]; do
    case $1 in
        --status)      STATUS="$2"; shift 2;;
        --environment) ENVIRONMENT="$2"; shift 2;;
        --migration)   MIGRATION="$2"; shift 2;;
        --message)     MESSAGE="$2"; shift 2;;
        *) echo "Unknown argument: $1"; exit 1;;
    esac
done

# Build the deployment summary
TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')
PIPELINE="${CI_PIPELINE_ID:-local}"
TRIGGERED_BY="${GITLAB_USER_LOGIN:-local}"
COMMIT="${CI_COMMIT_SHORT_SHA:-local}"
BRANCH="${CI_COMMIT_REF_NAME:-local}"
PROJECT_URL="${CI_PROJECT_URL:-local}"
PIPELINE_URL="${PROJECT_URL}/pipelines/${PIPELINE}"

# ---------------------------------------------------------------------------
# Always: Print structured deployment summary to pipeline log
# ---------------------------------------------------------------------------
echo ""
echo "============================================"
echo "DEPLOYMENT SUMMARY"
echo "============================================"
echo "Status:       $STATUS"
echo "Environment:  $ENVIRONMENT"
echo "Migration:    $MIGRATION"
echo "Message:      $MESSAGE"
echo "Timestamp:    $TIMESTAMP"
echo "Triggered by: $TRIGGERED_BY"
echo "Pipeline:     $PIPELINE"
echo "Commit:       $COMMIT"
echo "Branch:       $BRANCH"
if [ "$STATUS" = "success" ]; then
    echo "Result:       DEPLOYMENT SUCCESSFUL"
elif [ "$STATUS" = "failed" ]; then
    echo "Result:       DEPLOYMENT FAILED — CHECK LOGS"
elif [ "$STATUS" = "rollback" ]; then
    echo "Result:       ROLLBACK EXECUTED"
fi
echo "============================================"
echo ""

# ---------------------------------------------------------------------------
# Optional: Send webhook notification (Slack, Teams, etc.)
# Set WEBHOOK_URL as a GitLab CI/CD variable to enable
# ---------------------------------------------------------------------------
if [ -n "$WEBHOOK_URL" ]; then
    echo "Sending webhook notification..."

    # Build JSON payload (works with Slack incoming webhooks)
    if [ "$STATUS" = "success" ]; then
        EMOJI=":white_check_mark:"
        COLOR="#36a64f"
    elif [ "$STATUS" = "failed" ]; then
        EMOJI=":x:"
        COLOR="#ff0000"
    elif [ "$STATUS" = "rollback" ]; then
        EMOJI=":warning:"
        COLOR="#ff9900"
    else
        EMOJI=":question:"
        COLOR="#cccccc"
    fi

    PAYLOAD=$(cat <<EOFPAYLOAD
{
    "text": "${EMOJI} Database deployment: ${STATUS}",
    "attachments": [{
        "color": "${COLOR}",
        "fields": [
            {"title": "Environment", "value": "${ENVIRONMENT}", "short": true},
            {"title": "Migration", "value": "${MIGRATION}", "short": true},
            {"title": "Triggered by", "value": "${TRIGGERED_BY}", "short": true},
            {"title": "Pipeline", "value": "<${PIPELINE_URL}|#${PIPELINE}>", "short": true},
            {"title": "Message", "value": "${MESSAGE}", "short": false}
        ]
    }]
}
EOFPAYLOAD
)

    # Send the webhook
    if command -v curl &> /dev/null; then
        response=$(curl -s -o /dev/null -w "%{http_code}" \
            -X POST -H "Content-Type: application/json" \
            -d "$PAYLOAD" "$WEBHOOK_URL")
        if [ "$response" = "200" ]; then
            echo "Notification sent successfully."
        else
            echo "WARNING: Webhook returned HTTP $response (notification may not have been delivered)"
        fi
    else
        echo "WARNING: curl not available — cannot send webhook"
    fi
else
    echo "No WEBHOOK_URL configured — skipping external notification."
    echo "To enable: add WEBHOOK_URL as a GitLab CI/CD variable."
fi

echo "AUDIT: Notification sent for $ENVIRONMENT deployment ($STATUS) at $TIMESTAMP"
exit 0
