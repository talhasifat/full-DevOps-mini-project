# Log group must exist BEFORE the agent starts: the instance role
# can write to it, but is not allowed to create log groups.
resource "aws_cloudwatch_log_group" "backend" {
  name              = "/nexora/${var.team}/backend"
  retention_in_days = 3
}

# Required: automatic recovery when the underlying hardware fails
resource "aws_cloudwatch_metric_alarm" "ec2_recover" {
  alarm_name          = "nexora-${var.team}-ec2-recover"
  alarm_description   = "Recover the PROD instance when the system status check fails"
  namespace           = "AWS/EC2"
  metric_name         = "StatusCheckFailed_System"
  dimensions          = { InstanceId = aws_instance.prod.id }
  statistic           = "Maximum"
  period              = 60
  evaluation_periods  = 2
  threshold           = 0
  comparison_operator = "GreaterThanThreshold"
  treat_missing_data  = "missing"
  alarm_actions = [
    "arn:aws:automate:${var.region}:ec2:recover",
    aws_sns_topic.alerts.arn,
  ]
}

# Optional but easy to justify: sustained high CPU on a small burstable instance
resource "aws_cloudwatch_metric_alarm" "ec2_cpu_high" {
  alarm_name          = "nexora-${var.team}-ec2-cpu-high"
  alarm_description   = "CPU above 80% for 10 minutes"
  namespace           = "AWS/EC2"
  metric_name         = "CPUUtilization"
  dimensions          = { InstanceId = aws_instance.prod.id }
  statistic           = "Average"
  period              = 300
  evaluation_periods  = 2
  threshold           = 80
  comparison_operator = "GreaterThanThreshold"
  treat_missing_data  = "notBreaching"
  alarm_actions       = [aws_sns_topic.alerts.arn]
  ok_actions          = [aws_sns_topic.alerts.arn]
}