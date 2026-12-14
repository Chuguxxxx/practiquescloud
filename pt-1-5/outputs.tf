# Valores que Terraform muestra al terminar el despliegue

# Identificadores de todas las instancias públicas.
output "public_instance_ids" {
  description = "IDs de las instancias EC2 públicas."
  value       = aws_instance.public[*].id
}

# Identificadores de todas las instancias privadas.
output "private_instance_ids" {
  description = "IDs de las instancias EC2 privadas."
  value       = aws_instance.private[*].id
}

# Direcciones IP públicas de las instancias públicas.
output "public_instance_ips" {
  description = "Direcciones IP públicas de las instancias públicas."
  value       = aws_instance.public[*].public_ip
}

# Direcciones IP privadas de todas las instancias, con una clave por instancia.
output "all_instances_private_ips" {
  description = "Direcciones IP privadas de todas las instancias."
  value = merge(
    { for i, instancia in aws_instance.public : "public-${i + 1}" => instancia.private_ip },
    { for i, instancia in aws_instance.private : "private-${i + 1}" => instancia.private_ip }
  )
}

# Nombre del bucket S3. Si create_s3_bucket es false no hay bucket y el output
# devuelve null sin provocar errores.
output "s3_bucket_name" {
  description = "Nombre del bucket S3 creado, o null si no se ha creado."
  value       = length(aws_s3_bucket.bucket) > 0 ? aws_s3_bucket.bucket[0].bucket : null
}
