output "workload_instance_id" {
  description = "EC2 instance ID for the Git workload."
  value       = aws_instance.git_workload.id
}

output "workload_private_ip" {
  description = "Private IP address for the Git workload."
  value       = aws_instance.git_workload.private_ip
}

output "workload_public_ip" {
  description = "Public IP address used for approved SSH administration of the Git workload."
  value       = aws_instance.git_workload.public_ip
}

output "proxy_instance_id" {
  description = "EC2 instance ID for the NGINX proxy."
  value       = aws_instance.nginx_proxy.id
}

output "proxy_private_ip" {
  description = "Private IP address for the NGINX proxy."
  value       = aws_instance.nginx_proxy.private_ip
}

output "proxy_public_ip" {
  description = "Public IP address used for approved SSH administration of the NGINX proxy."
  value       = aws_instance.nginx_proxy.public_ip
}