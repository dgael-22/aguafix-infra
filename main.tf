# ---------------------------------------------------------------------------
# AMI: Ubuntu 24.04 LTS x86_64 oficial de Canonical
# ---------------------------------------------------------------------------
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# ---------------------------------------------------------------------------
# Key pair: solo se sube la llave PÚBLICA
# ---------------------------------------------------------------------------
resource "aws_key_pair" "this" {
  key_name   = "${var.project_name}-key"
  public_key = file(pathexpand(var.ssh_public_key_path))
}

# ---------------------------------------------------------------------------
# Security group: SSH, HTTP y HTTPS. PostgreSQL NO se expone.
# ---------------------------------------------------------------------------
resource "aws_security_group" "api" {
  name        = "${var.project_name}-sg"
  description = "AguaFix: SSH, HTTP y HTTPS"

  ingress {
    description = "SSH (despliegue desde GitHub Actions y administracion)"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.ssh_allowed_cidr]
  }

  ingress {
    description = "HTTP: API en el dominio de No-IP"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "HTTPS: API para el front publicado con https"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "Salida a internet (Docker Hub, S3, SMTP, No-IP)"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# ---------------------------------------------------------------------------
# Archivos que el user_data escribe en la EC2
# ---------------------------------------------------------------------------
locals {
  instance_profile_name = var.existing_instance_profile != "" ? var.existing_instance_profile : one(aws_iam_instance_profile.api[*].name)

  # Variables que leen docker compose y la API (/opt/aguafix/.env)
  app_env = {
    DOCKER_IMAGE           = var.docker_image
    DOMAIN                 = var.noip_hostname
    PORT                   = "3000"
    CORS_ORIGIN            = var.cors_origin
    DB_NAME                = var.db_name
    DB_USER                = var.db_user
    DB_PASSWORD            = var.db_password
    DB_MIGRATIONS_RUN      = "true"
    JWT_SECRET             = var.jwt_secret
    JWT_EXPIRES_IN_SECONDS = "86400"
    AWS_REGION             = var.aws_region
    AWS_S3_BUCKET          = aws_s3_bucket.photos.bucket
    MAIL_HOST              = var.mail_host
    MAIL_PORT              = tostring(var.mail_port)
    MAIL_USER              = var.mail_user
    MAIL_PASSWORD          = var.mail_password
    MAIL_FROM              = var.mail_from != "" ? var.mail_from : "AguaFix <${var.mail_user}>"
    MAINTENANCE_EMAIL      = var.maintenance_email
  }

  # Valores entre comillas simples: docker compose y bash los leen literalmente
  app_env_file = join("\n", [for key, value in local.app_env : "${key}='${value}'"])

  noip_env_file = join("\n", [
    "NOIP_USERNAME='${var.noip_username}'",
    "NOIP_PASSWORD='${var.noip_password}'",
    "NOIP_HOSTNAME='${var.noip_hostname}'",
  ])

  user_data = templatefile("${path.module}/scripts/user_data.sh.tftpl", {
    app_env_b64     = base64encode(local.app_env_file)
    noip_env_b64    = base64encode(local.noip_env_file)
    compose_b64     = filebase64("${path.module}/scripts/compose.yaml")
    caddyfile_b64   = filebase64("${path.module}/scripts/Caddyfile")
    noip_script_b64 = filebase64("${path.module}/scripts/noip-update.sh")
  })
}

# ---------------------------------------------------------------------------
# EC2
# ---------------------------------------------------------------------------
resource "aws_instance" "api" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.instance_type
  key_name               = aws_key_pair.this.key_name
  vpc_security_group_ids = [aws_security_group.api.id]
  iam_instance_profile   = local.instance_profile_name

  user_data = local.user_data
  # Si cambian las variables, la instancia se recrea para aplicar el nuevo
  # user_data. OJO: recrearla borra la base de datos (vive en el disco raíz).
  user_data_replace_on_change = true

  # IMDSv2 obligatorio; hop limit 2 para que el contenedor de la API
  # pueda leer las credenciales temporales del rol de la instancia.
  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 2
  }

  root_block_device {
    volume_size           = var.root_volume_size
    volume_type           = "gp3"
    encrypted             = true
    delete_on_termination = true
  }

  tags = {
    Name = "${var.project_name}-api"
  }

  depends_on = [aws_s3_bucket_policy.photos_public_read]
}
