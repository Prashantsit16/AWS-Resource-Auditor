# Architecture

# Overview:

AWS Resource Auditor is a Bash script that uses AWS CLI to query AWS services and generate a read-only cost optimization report.
I built this project to practice cloud auditing, AWS CLI automation, and DevOps-style cost optimization.

# What It Checks

- Unattached EBS volumes
- Idle Elastic IPs
- Potentially oversized EC2 instances using CloudWatch CPU utilization

# Features:

- Scan one AWS region
- Scan all AWS regions
- Configure CPU threshold for EC2 review
- Save audit report to a file
- Read-only execution, no automatic deletion or modification

# Tech Stack:
- Bash
- AWS CLI
- Amazon EC2
- Amazon EBS
- Elastic IP
- Amazon CloudWatch

## Usage of commands that i have done :

#Show help:

```bash
./auditor.sh --help

#Scan default region: 
./auditor.sh

#Scan a specific region:
./auditor.sh --region ap-south-1

#Scan all regions:
./auditor.sh --all

#Change CPU threshold:
./auditor.sh --all --threshold 15

#Save report By:
./auditor.sh --region ap-south-1 --output sample-output/demo-report.txt

#Sample Output:
A sample audit report is available here: sample-output/demo-report.txt


## Why This Tool Is Read-Only
The script only uses AWS describe APIs and CloudWatch metric queries. It does not delete, stop, resize, or modify any resource.
This makes it safer to run because it gives visibility and recommendations without taking automatic action.

## Limitations:
1. CPU alone is not enough for complete EC2 rightsizing.
2. Memory metrics require CloudWatch Agent and are not included by default.
3. The script does not calculate exact cost savings yet.
4. The script does not automatically remediate resources.

##Future Improvements
1. Add CSV and JSON output formats
2. Add estimated monthly savings
3. Add Slack or email alerts
4. Schedule audits using cron
5. Add checks for RDS, S3, Load Balancers and snapshots
