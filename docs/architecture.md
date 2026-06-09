# Architecture

## Overview

AWS Resource Auditor is a Bash-based CLI tool I built to find common AWS cost leaks.

The idea is simple: cloud resources can stay running or allocated even when they are no longer useful. This script checks for a few of those cases and prints a read-only audit report.

Right now, it checks for:

- unattached EBS volumes
- idle Elastic IPs
- EC2 instances that may be oversized based on low CPU usage

## How It Works

The script uses AWS CLI commands behind the scenes.

When I run the script, I can either scan one region by :
Bash - ./auditor.sh --region ap-south-1

or scan through all regions:
Bash - ./auditor.sh --all

#The basic flow is:

1. Read the command-line options.
2. Decide whether to scan one region or all regions.
3. For each region, call AWS APIs through AWS CLI.
4. Print the findings in the terminal.
5. If an output file is passed, save the same report to a file.

##Resource Checks

# Unattached EBS Volumes:
The script looks for EBS volumes whose state is available. In AWS, an available EBS volume means the volume exists but is not attached to an EC2 instance. Since EBS volumes can still cost money even when unattached, these are useful to flag.

#Idle Elastic IPs:
The script checks Elastic IPs where AssociationId is missing.
That means the Elastic IP is allocated in the account but not attached to a resource. This is another common source of unnecessary cloud cost.

#Potentially Oversized EC2 Instances:
For EC2 instances, the script first checks running instances. Then it pulls average CPU utilization from CloudWatch for the last 7 days.
If the average CPU is below the threshold, the instance is shown as a candidate for review.
I treated this as a recommendation only, because CPU alone is not enough to prove that an instance should be downsized. In a real production setup, I would also check memory, network, disk I/O, and workload patterns.

#Why It Is Read-Only:
I intentionally kept the tool read-only.
The script only uses AWS describe commands and CloudWatch metric queries. It does not delete, stop, resize, or modify any resource.
This makes it safer to run in a real AWS account because it gives visibility without making automatic changes.

#AWS Services Used
1. Amazon EC2 for instances, regions, Elastic IPs, and volume-related APIs
2. Amazon EBS for unattached volume checks
3. Amazon CloudWatch for CPU utilization metrics

#Current Limitations
1. It does not calculate exact cost savings yet.
2. It does not include memory usage because that requires CloudWatch Agent.
3. The EC2 rightsizing logic is based only on CPU utilization.
4. It does not automatically remediate resources.
5. Future Improvements
6. Add CSV and JSON output formats
7. Add estimated monthly savings
8. Add cron scheduling for weekly audits
9. Add Slack or email alerts
10.Extend checks to RDS, S3, Load Balancers, and snapshots

