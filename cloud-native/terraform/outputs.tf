output "node_instance_ids" {
  description = "Instance IDs for SSM access and the Ansible dynamic inventory."
  value       = { for name, node in aws_instance.node : name => node.id }
}

output "node_private_ips" {
  description = "Private addresses for cluster nodes."
  value       = { for name, node in aws_instance.node : name => node.private_ip }
}

output "security_group_id" {
  description = "Security group shared by private cluster nodes."
  value       = aws_security_group.nodes.id
}

output "vpc_id" {
  description = "VPC containing the private nodes."
  value       = aws_vpc.cluster.id
}
