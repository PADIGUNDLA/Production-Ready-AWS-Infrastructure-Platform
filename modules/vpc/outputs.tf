output "vpc_id" {
  description = "ID of the VPC."
  value       = aws_vpc.this.id
}

output "availability_zones" {
  description = "Availability zones used by the network."
  value       = local.availability_zones
}

output "public_subnet_ids" {
  description = "IDs of the public subnets."
  value       = [for az in local.availability_zones : aws_subnet.public[az].id]
}

output "app_subnet_ids" {
  description = "IDs of the private application subnets."
  value       = [for az in local.availability_zones : aws_subnet.app[az].id]
}

output "database_subnet_ids" {
  description = "IDs of the isolated database subnets."
  value       = [for az in local.availability_zones : aws_subnet.database[az].id]
}
