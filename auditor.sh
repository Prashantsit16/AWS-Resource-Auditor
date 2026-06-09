#!/bin/bash

DEFAULT_REGION="ap-south-1"
CPU_THRESHOLD=10
SCAN_ALL=false
REGION=""
OUTPUT_FILE=""

show_help() {
  echo "AWS Resource Auditor"
  echo
  echo "Usage:"
  echo "  ./auditor.sh [options]"
  echo
  echo "Options:"
  echo "  --all                  Scan all AWS regions"
  echo "  --region REGION        Scan a specific region"
  echo "  --threshold NUMBER     CPU threshold for oversized EC2 detection"
  echo "  --output FILE          Save report to a file"
  echo "  --help                 Show help"
}

while [ $# -gt 0 ]; do
  case "$1" in
    --all)
      SCAN_ALL=true
      shift
      ;;
    --region)
      REGION="$2"
      shift 2
      ;;
    --threshold)
      CPU_THRESHOLD="$2"
      shift 2
      ;;
    --output)
      OUTPUT_FILE="$2"
      shift 2
      ;;
    --help)
      show_help
      exit 0
      ;;
    *)
      echo "Unknown option: $1"
      show_help
      exit 1
      ;;
  esac
done

get_average_cpu() {
  local REGION=$1
  local INSTANCE_ID=$2

  local START_TIME
  local END_TIME

  START_TIME=$(date -u -d "7 days ago" +"%Y-%m-%dT%H:%M:%SZ")
  END_TIME=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

  aws cloudwatch get-metric-statistics \
    --region "$REGION" \
    --namespace AWS/EC2 \
    --metric-name CPUUtilization \
    --dimensions Name=InstanceId,Value="$INSTANCE_ID" \
    --statistics Average \
    --period 86400 \
    --start-time "$START_TIME" \
    --end-time "$END_TIME" \
    --query "Datapoints[].Average" \
    --output text | awk '{
      sum=0;
      count=0;
      for (i=1; i<=NF; i++) {
        sum += $i;
        count++;
      }
      if (count > 0) {
        printf "%.2f", sum/count;
      } else {
        printf "N/A";
      }
    }'
}

audit_region() {
  local REGION=$1

  echo
  echo "Region: $REGION"
  echo "--------------------------------"

  echo
  echo "Unattached EBS Volumes:"
  aws ec2 describe-volumes \
    --region "$REGION" \
    --filters Name=status,Values=available \
    --query --query "Volumes[*].{VolumeId:VolumeId,SizeGB:Size,Type:VolumeType,State:State,Created:CreateTime}" \
    --output table

  echo
  echo "Idle Elastic IPs:"
  aws ec2 describe-addresses \
    --region "$REGION" \
    --query "Addresses[?AssociationId==null].{PublicIp:PublicIp,AllocationId:AllocationId,Domain:Domain}" \
    --output table

  echo
  echo "Potentially Oversized EC2 Instances:"
  INSTANCES=$(aws ec2 describe-instances \
    --region "$REGION" \
    --filters Name=instance-state-name,Values=running \
    --query "Reservations[*].Instances[*].[InstanceId,InstanceType]" \
    --output text)

  if [ -z "$INSTANCES" ]; then
    echo "No running EC2 instances found."
    return
  fi

  echo "$INSTANCES" | while read -r INSTANCE_ID INSTANCE_TYPE; do
    CPU_AVG=$(get_average_cpu "$REGION" "$INSTANCE_ID")

    if [ "$CPU_AVG" != "N/A" ]; then
      IS_LOW_CPU=$(awk -v cpu="$CPU_AVG" -v threshold="$CPU_THRESHOLD" 'BEGIN { print cpu < threshold ? "yes" : "no" }')

      if [ "$IS_LOW_CPU" == "yes" ]; then
        echo "Instance: $INSTANCE_ID | Type: $INSTANCE_TYPE | Avg CPU: ${CPU_AVG}% | Recommendation: Review for downsizing"
      fi
    fi
  done
}

run_audit() {
  echo "================================"
  echo "AWS Resource Auditor"
  echo "================================"
  echo "CPU threshold: ${CPU_THRESHOLD}%"
  echo "Mode: Read-only audit"

  if [ "$SCAN_ALL" = true ]; then
    REGIONS=$(aws ec2 describe-regions \
      --query "Regions[].RegionName" \
      --output text)

    for REGION_NAME in $REGIONS; do
      audit_region "$REGION_NAME"
    done
  else
    REGION_NAME=${REGION:-$DEFAULT_REGION}
    audit_region "$REGION_NAME"
  fi
}

if [ -n "$OUTPUT_FILE" ]; then
  OUTPUT_DIR=$(dirname "$OUTPUT_FILE")

  if [ "$OUTPUT_DIR" != "." ]; then
    mkdir -p "$OUTPUT_DIR"
  fi

  run_audit | tee "$OUTPUT_FILE"
else
  run_audit
fi
