output "public_ip" {
  description = "IP pública de la EC2"
  value       = aws_instance.api.public_ip
}

# El hostname es una variable sensitive, pero no es un secreto (es un dominio
# público); nonsensitive permite mostrar la URL sin exponer usuario ni contraseña.
output "api_url" {
  description = "URL de la API con el dominio de No-IP"
  value       = nonsensitive("http://${var.noip_hostname}/")
}

output "api_url_https" {
  description = "URL HTTPS (certificado de Let's Encrypt; puede tardar unos minutos)"
  value       = nonsensitive("https://${var.noip_hostname}/")
}

output "ssh_command" {
  description = "Comando para entrar a la EC2"
  value       = "ssh -i ${trimsuffix(var.ssh_public_key_path, ".pub")} ubuntu@${aws_instance.api.public_ip}"
}

output "s3_bucket_name" {
  description = "Bucket donde se guardan las fotos"
  value       = aws_s3_bucket.photos.bucket
}

output "instance_id" {
  description = "ID de la instancia EC2"
  value       = aws_instance.api.id
}
