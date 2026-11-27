@echo off
set R=us-east-2
set T=t04-rigel

echo ===== 1. EC2 INSTANCES =====
aws ec2 describe-instances --filters "Name=tag:Team,Values=%T%" "Name=instance-state-name,Values=pending,running,stopping,stopped" --query "Reservations[].Instances[].[InstanceId,InstanceType,State.Name,LaunchTime,Placement.AvailabilityZone,Architecture]" --output table --region %R%

echo.
echo ===== 2. EBS VOLUMES =====
aws ec2 describe-volumes --filters "Name=tag:Team,Values=%T%" --query "Volumes[].[VolumeId,Size,VolumeType,Iops,Throughput,State]" --output table --region %R%

echo.
echo ===== 3. ELASTIC IPs =====
aws ec2 describe-addresses --filters "Name=tag:Team,Values=%T%" --query "Addresses[].[PublicIp,AllocationId,InstanceId]" --output table --region %R%

echo.
echo ===== 4. SNAPSHOTS =====
aws ec2 describe-snapshots --owner-ids self --filters "Name=tag:Team,Values=%T%" --query "Snapshots[].[SnapshotId,VolumeSize,StartTime]" --output table --region %R%

echo.
echo ===== 5. ECR: total bytes per repository =====
aws ecr describe-images --repository-name opsflow-rigel-backend --query "sum(imageDetails[].imageSizeInBytes)" --region %R%
aws ecr describe-images --repository-name opsflow-rigel-frontend --query "sum(imageDetails[].imageSizeInBytes)" --region %R%

echo.
echo ===== 6. S3 BUCKETS (size and versioning) =====
for /f "tokens=3" %%b in ('aws s3 ls ^| findstr nexora-rigel') do (
  echo --- %%b ---
  aws s3 ls s3://%%b --recursive --summarize --human-readable
  aws s3api get-bucket-versioning --bucket %%b
)

echo.
echo ===== 7. CLOUDWATCH LOG GROUPS =====
aws logs describe-log-groups --log-group-name-prefix /nexora/rigel --query "logGroups[].[logGroupName,storedBytes,retentionInDays]" --output table --region %R%

echo.
echo ===== 8. CLOUDWATCH ALARMS =====
aws cloudwatch describe-alarms --alarm-name-prefix nexora-rigel --query "MetricAlarms[].[AlarmName,StateValue]" --output table --region %R%

echo.
echo ===== 9. SNS TOPICS =====
aws sns list-topics --query "Topics[].TopicArn" --output text --region %R% | findstr nexora-rigel

echo.
echo ===== 10. ALL TAGGED RESOURCES (catches anything forgotten) =====
aws resourcegroupstaggingapi get-resources --tag-filters Key=Team,Values=%T% --query "ResourceTagMappingList[].ResourceARN" --output text --region %R%