output "repository_urls" {
  description = "Push/pull URLs for each repository"
  value       = { for k, r in aws_ecr_repository.opsflow : k => r.repository_url }
}

output "repository_arns" {
  description = "ARNs, for scoping the CI user and EC2 role policies"
  value       = { for k, r in aws_ecr_repository.opsflow : k => r.arn }
}

output "vpc_id" {
  value = aws_vpc.main.id
}

output "public_subnet_id" {
  value = aws_subnet.public.id
}

output "security_group_id" {
  value = aws_security_group.prod.id
}

output "instance_profile_name" {
  description = "Attach this to the PROD EC2 instance (task D3-04)"
  value       = aws_iam_instance_profile.ec2.name
}

output "ec2_role_arn" {
  value = aws_iam_role.ec2.arn
}

output "prod_instance_id" {
  description = "PROD EC2 instance ID"
  value       = aws_instance.prod.id
}

output "prod_availability_zone" {
  description = "Availability Zone where PROD EC2 runs"
  value       = aws_instance.prod.availability_zone
}

output "prod_public_ip" {
  description = "Static Elastic IP of the PROD EC2 instance"
  value       = aws_eip.prod.public_ip
}

output "prod_ssh_command" {
  description = "SSH command using your local private key"
  value       = "ssh -i ~/.ssh/nexora-${var.team}-prod ubuntu@${aws_eip.prod.public_ip}"
}

output "alerts_topic_arn" {
  value = aws_sns_topic.alerts.arn
}